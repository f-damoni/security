{{- /*
  Trivy output template: turns findings into a Markdown table.
  Used by scripts/scan.sh (terminal) and the GitHub workflow (run Summary).
  One row per finding: severity, file:line, problem, how to fix, link to the rule.
  Covers two kinds of findings:
    - Misconfigurations: insecure settings in Terraform / Kubernetes / Dockerfiles
    - Secrets: passwords, keys and tokens written in the code
*/ -}}
| Severity | Line | Problem | Fix | ID |
|---|---|---|---|---|
{{- range . }}{{ $t := .Target }}
{{- range .Misconfigurations }}
| {{ .Severity }} | {{ $t }}:{{ .CauseMetadata.StartLine }} | {{ .Title }} | {{ .Resolution }} | [{{ .ID }}]({{ .PrimaryURL }}) |
{{- end }}
{{- range .Secrets }}
| {{ .Severity }} | {{ $t }}:{{ .StartLine }} | Secret in code: {{ .Title }} | Remove it from the code AND rotate it (it's in git history). Use OIDC or Key Vault instead. | {{ .RuleID }} |
{{- end }}
{{- end }}
