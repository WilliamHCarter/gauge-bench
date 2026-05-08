package main

import (
	"bufio"
	"encoding/hex"
	"fmt"
	"io"
	"os"
	"strconv"
	"strings"

	"github.com/rivo/uniseg"
)

const (
	backendName      = "uniseg"
	unicodeVersion   = "15.0.0"
	ambiguousWidth   = "narrow"
	invalidUTF8      = "unknown"
	ansiAwareWidth   = false
	ansiAwareCluster = false
)

func main() {
	if err := run(os.Stdin, os.Stdout); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func run(input io.Reader, output io.Writer) error {
	cases, err := readCorpus(input)
	if err != nil {
		return err
	}

	fmt.Fprintf(output, "backend\t%s\n", backendName)
	fmt.Fprintf(output, "unicode_version\t%s\n", unicodeVersion)
	fmt.Fprintf(output, "ansi_aware_width\t%s\n", strconv.FormatBool(ansiAwareWidth))
	fmt.Fprintf(output, "ansi_aware_graphemes\t%s\n", strconv.FormatBool(ansiAwareCluster))
	fmt.Fprintf(output, "ambiguous_width\t%s\n", ambiguousWidth)
	fmt.Fprintf(output, "invalid_utf8\t%s\n", invalidUTF8)
	fmt.Fprintln(output, "case\twidth\traw_graphemes\traw_grapheme_width_sum\texpected_divergence")

	for _, c := range cases {
		width := uniseg.StringWidth(string(c.bytes))
		graphemes, widthSum := graphemeStats(c.bytes)
		fmt.Fprintf(
			output,
			"%s\t%d\t%d\t%d\t%s\n",
			c.name,
			width,
			graphemes,
			widthSum,
			expectedDivergence(c.name),
		)
	}

	return nil
}

type corpusCase struct {
	name  string
	bytes []byte
}

func readCorpus(input io.Reader) ([]corpusCase, error) {
	scanner := bufio.NewScanner(input)
	scanner.Buffer(make([]byte, 1024), 1024*1024)

	cases := make([]corpusCase, 0, 32)
	for scanner.Scan() {
		line := strings.TrimSpace(scanner.Text())
		if line == "" || strings.HasPrefix(line, "#") || line == "case\tbytes_hex" {
			continue
		}

		fields := strings.Split(line, "\t")
		if len(fields) != 2 {
			return nil, fmt.Errorf("invalid corpus row: %q", line)
		}

		bytes, err := hex.DecodeString(fields[1])
		if err != nil {
			return nil, fmt.Errorf("invalid hex for case %q: %w", fields[0], err)
		}
		cases = append(cases, corpusCase{
			name:  fields[0],
			bytes: bytes,
		})
	}
	if err := scanner.Err(); err != nil {
		return nil, err
	}
	if len(cases) == 0 {
		return nil, fmt.Errorf("empty corpus")
	}

	return cases, nil
}

func graphemeStats(bytes []byte) (count int, widthSum int) {
	state := -1
	rest := bytes
	for len(rest) > 0 {
		var cluster []byte
		var width int
		cluster, rest, width, state = uniseg.FirstGraphemeCluster(rest, state)
		if len(cluster) == 0 {
			break
		}
		count++
		widthSum += width
	}
	return count, widthSum
}

func expectedDivergence(name string) string {
	switch name {
	case "ansi_sgr", "ansi_osc8", "logs_ansi", "git_diff", "hyperlinks":
		return "ansi-awareness"
	case "malformed":
		return "invalid-utf8-policy"
	case "special_emdash":
		return "special-emdash-width"
	default:
		return "none"
	}
}
