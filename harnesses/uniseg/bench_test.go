package main

import (
	"flag"
	"os"
	"testing"

	"github.com/rivo/uniseg"
)

var (
	corpusPath = flag.String("corpus", "", "path to Gauge corpus TSV from `zig build corpus`")
	benchCases []corpusCase
	benchSink  int
)

func loadBenchCases(b *testing.B) []corpusCase {
	b.Helper()
	if len(benchCases) != 0 {
		return benchCases
	}
	if *corpusPath == "" {
		b.Fatal("missing -corpus path; pass it after -args")
	}
	file, err := os.Open(*corpusPath)
	if err != nil {
		b.Fatalf("open corpus: %v", err)
	}
	defer file.Close()

	cases, err := readCorpus(file)
	if err != nil {
		b.Fatalf("read corpus: %v", err)
	}
	benchCases = cases
	return benchCases
}

func BenchmarkStringWidth(b *testing.B) {
	for _, c := range loadBenchCases(b) {
		text := string(c.bytes)
		b.Run(c.name, func(b *testing.B) {
			b.ReportAllocs()
			b.SetBytes(int64(len(c.bytes)))
			var checksum int
			for i := 0; i < b.N; i++ {
				checksum += uniseg.StringWidth(text)
			}
			benchSink += checksum
		})
	}
}

func BenchmarkFirstGraphemeCluster(b *testing.B) {
	for _, c := range loadBenchCases(b) {
		b.Run(c.name, func(b *testing.B) {
			b.ReportAllocs()
			b.SetBytes(int64(len(c.bytes)))
			var checksum int
			for i := 0; i < b.N; i++ {
				rest := c.bytes
				state := -1
				for len(rest) > 0 {
					var cluster []byte
					var width int
					cluster, rest, width, state = uniseg.FirstGraphemeCluster(rest, state)
					if len(cluster) == 0 {
						break
					}
					checksum += len(cluster)
					checksum += width
				}
			}
			benchSink += checksum
		})
	}
}

func BenchmarkFirstGraphemeClusterInString(b *testing.B) {
	for _, c := range loadBenchCases(b) {
		text := string(c.bytes)
		b.Run(c.name, func(b *testing.B) {
			b.ReportAllocs()
			b.SetBytes(int64(len(c.bytes)))
			var checksum int
			for i := 0; i < b.N; i++ {
				rest := text
				state := -1
				for len(rest) > 0 {
					var cluster string
					var width int
					cluster, rest, width, state = uniseg.FirstGraphemeClusterInString(rest, state)
					if len(cluster) == 0 {
						break
					}
					checksum += len(cluster)
					checksum += width
				}
			}
			benchSink += checksum
		})
	}
}

func BenchmarkStepString(b *testing.B) {
	for _, c := range loadBenchCases(b) {
		text := string(c.bytes)
		b.Run(c.name, func(b *testing.B) {
			b.ReportAllocs()
			b.SetBytes(int64(len(c.bytes)))
			var checksum int
			for i := 0; i < b.N; i++ {
				rest := text
				state := -1
				for len(rest) > 0 {
					var cluster string
					var boundaries int
					cluster, rest, boundaries, state = uniseg.StepString(rest, state)
					if len(cluster) == 0 {
						break
					}
					checksum += len(cluster)
					checksum += boundaries >> uniseg.ShiftWidth
				}
			}
			benchSink += checksum
		})
	}
}
