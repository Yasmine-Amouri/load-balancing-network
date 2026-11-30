// rxload retains every outcome and aggregates latency into microsecond bins.
package main

import (
	"encoding/json"
	"flag"
	"fmt"
	"io"
	"net/http"
	"os"
	"sort"
	"strconv"
	"time"
)

type sample struct {
	codes            map[int]uint64
	latencies        map[int64]uint64
	transport, bytes uint64
}

func worker(client *http.Client, url string, requests int, interval time.Duration, start <-chan struct{}, deadline *time.Time) sample {
	result := sample{codes: make(map[int]uint64), latencies: make(map[int64]uint64)}
	<-start
	var ticks <-chan time.Time
	if interval > 0 {
		ticker := time.NewTicker(interval)
		defer ticker.Stop()
		ticks = ticker.C
	}
	for i := 0; requests == 0 || i < requests; i++ {
		if !deadline.IsZero() && !time.Now().Before(*deadline) {
			break
		}
		if ticks != nil {
			if tick := <-ticks; !deadline.IsZero() && !tick.Before(*deadline) {
				break
			}
		}
		begin := time.Now()
		response, err := client.Get(url)
		if err != nil {
			result.transport++
			continue
		}
		bytes, err := io.Copy(io.Discard, response.Body)
		response.Body.Close()
		if err != nil {
			result.transport++
			continue
		}
		result.bytes += uint64(bytes)
		result.codes[response.StatusCode]++
		result.latencies[time.Since(begin).Microseconds()]++
	}
	return result
}

func percentiles(histogram map[int64]uint64, count uint64) map[string]float64 {
	values := make([]int64, 0, len(histogram))
	for value := range histogram {
		values = append(values, value)
	}
	sort.Slice(values, func(i, j int) bool { return values[i] < values[j] })
	result := make(map[string]float64)
	if count == 0 {
		return result
	}
	targets := []uint64{50, 95, 99, 100}
	var cumulative uint64
	for _, value := range values {
		cumulative += histogram[value]
		for len(targets) > 0 && cumulative >= (count*targets[0]+99)/100 {
			result[strconv.FormatUint(targets[0], 10)] = float64(value) / 1e6
			targets = targets[1:]
		}
	}
	return result
}

func main() {
	concurrency := flag.Int("c", 50, "concurrent workers")
	rate := flag.Int("q", 0, "maximum requests per second per worker (0: unlimited)")
	duration := flag.Duration("z", 0, "duration of request issuance")
	requests := flag.Int("n", 0, "total request count")
	flag.Parse()
	if flag.NArg() != 1 || *concurrency < 1 || *rate < 0 || *rate > int(time.Second) ||
		*requests < 0 || *duration < 0 || (*requests == 0) == (*duration == 0) ||
		(*requests > 0 && *requests < *concurrency) {
		flag.Usage()
		os.Exit(2)
	}
	transport := http.DefaultTransport.(*http.Transport).Clone()
	transport.MaxIdleConns = *concurrency
	transport.MaxIdleConnsPerHost = *concurrency
	transport.DisableCompression = true
	client := &http.Client{
		Transport: transport,
		Timeout:   20 * time.Second,
		CheckRedirect: func(_ *http.Request, _ []*http.Request) error {
			return http.ErrUseLastResponse
		},
	}
	var interval time.Duration
	if *rate > 0 {
		interval = time.Second / time.Duration(*rate)
	}
	results := make(chan sample, *concurrency)
	start := make(chan struct{})
	var deadline time.Time
	for i := 0; i < *concurrency; i++ {
		count := *requests / *concurrency
		if i < *requests % *concurrency {
			count++
		}
		go func() { results <- worker(client, flag.Arg(0), count, interval, start, &deadline) }()
	}
	begin := time.Now()
	if *duration > 0 {
		deadline = begin.Add(*duration)
	}
	close(start)
	total := sample{codes: make(map[int]uint64), latencies: make(map[int64]uint64)}
	var completed uint64
	var latencySum float64
	for i := 0; i < *concurrency; i++ {
		result := <-results
		for code, count := range result.codes {
			total.codes[code] += count
			completed += count
		}
		for latency, count := range result.latencies {
			total.latencies[latency] += count
			latencySum += float64(latency) * float64(count)
		}
		total.transport += result.transport
		total.bytes += result.bytes
	}
	var meanLatency *float64
	if completed > 0 {
		mean := latencySum / float64(completed) / 1e6
		meanLatency = &mean
	}
	output := struct {
		Generator   string             `json:"generator"`
		Started     time.Time          `json:"started_at"`
		Duration    float64            `json:"duration_seconds"`
		Responses   map[int]uint64     `json:"responses"`
		Failures    uint64             `json:"transport_errors"`
		Bytes       uint64             `json:"bytes_received"`
		Latency     map[string]float64 `json:"latency_seconds"`
		MeanLatency *float64           `json:"mean_latency_seconds,omitempty"`
	}{"rxload", begin.UTC(), time.Since(begin).Seconds(), total.codes, total.transport,
		total.bytes, percentiles(total.latencies, completed), meanLatency}
	if err := json.NewEncoder(os.Stdout).Encode(output); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}
