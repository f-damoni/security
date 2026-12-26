{{- /*
  Trivy output template: turns findings into a Markdown table.
  Used by scripts/scan.sh (terminal) and the GitHub workflow (run Summary).
  One row per finding: severity, file:line, problem, how to fix, link to the rule.
*/ -}}
| Severity | Line | Problem | Fix | ID |
|---|---|---|---|---|
{{- range . }}{{ $t := .Target }}{{ range .Misconfigurations }}
| {{ .Severity }} | {{ $t }}:{{ .CauseMetadata.StartLine }} | {{ .Title }} | {{ .Resolution }} | [{{ .ID }}]({{ .PrimaryURL }}) |
{{- end }}{{ end }}
