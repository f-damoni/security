| Severity | Line | Problem | Fix | ID |
|---|---|---|---|---|
{{- range . }}{{ $t := .Target }}{{ range .Misconfigurations }}
| {{ .Severity }} | {{ $t }}:{{ .CauseMetadata.StartLine }} | {{ .Title }} | {{ .Resolution }} | [{{ .ID }}]({{ .PrimaryURL }}) |
{{- end }}{{ end }}
