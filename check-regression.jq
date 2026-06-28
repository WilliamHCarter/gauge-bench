def result_key:
  .operation + "\u0000" + .case;

def result_index:
  reduce .results[] as $result ({}; .[$result | result_key] = $result);

($baseline[0]) as $baseline_doc
| ($current[0]) as $current_doc
| ($threshold | tonumber) as $limit
| ($baseline_doc | result_index) as $baseline_results
| reduce $current_doc.results[] as $current_result (
    {
      threshold: $limit,
      checked: 0,
      failures: [],
      missing_baseline: []
    };
    ($current_result | result_key) as $key
    | ($baseline_results[$key]) as $baseline_result
    | if $baseline_result == null then
        .missing_baseline += [
          {
            operation: $current_result.operation,
            case: $current_result.case
          }
        ]
      else
        .checked += 1
        | ($baseline_result.med_ns_per_byte) as $baseline_ns_per_byte
        | ($current_result.med_ns_per_byte) as $current_ns_per_byte
        | ($current_ns_per_byte / $baseline_ns_per_byte) as $ratio
        | if $ratio > $limit then
            .failures += [
              {
                operation: $current_result.operation,
                case: $current_result.case,
                baseline_ns_per_byte: $baseline_ns_per_byte,
                current_ns_per_byte: $current_ns_per_byte,
                ratio: $ratio,
                baseline_p75_ns_per_byte: $baseline_result.p75_ns_per_byte,
                current_p75_ns_per_byte: $current_result.p75_ns_per_byte,
                baseline_mad_pct: $baseline_result.mad_pct,
                current_mad_pct: $current_result.mad_pct
              }
            ]
          else
            .
          end
      end
  )
| .failed = ((.failures | length) > 0)
| if .failed then
    halt_error(1)
  else
    .
  end
