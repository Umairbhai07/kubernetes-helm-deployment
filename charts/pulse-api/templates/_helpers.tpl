{{/* Chart name, truncated to the 63-character DNS label limit. */}}
{{- define "pulse-api.name" -}}
{{- default .Chart.Name .Values.nameOverride | trunc 63 | trimSuffix "-" }}
{{- end }}

{{/* Fully qualified app name. */}}
{{- define "pulse-api.fullname" -}}
{{- if .Values.fullnameOverride }}
{{- .Values.fullnameOverride | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- $name := default .Chart.Name .Values.nameOverride }}
{{- if contains $name .Release.Name }}
{{- .Release.Name | trunc 63 | trimSuffix "-" }}
{{- else }}
{{- printf "%s-%s" .Release.Name $name | trunc 63 | trimSuffix "-" }}
{{- end }}
{{- end }}
{{- end }}

{{- define "pulse-api.chart" -}}
{{- printf "%s-%s" .Chart.Name .Chart.Version | replace "+" "_" | trunc 63 | trimSuffix "-" }}
{{- end }}

{{- define "pulse-api.labels" -}}
helm.sh/chart: {{ include "pulse-api.chart" . }}
{{ include "pulse-api.selectorLabels" . }}
app.kubernetes.io/version: {{ include "pulse-api.imageTag" . | quote }}
app.kubernetes.io/managed-by: {{ .Release.Service }}
app.kubernetes.io/part-of: pulse-api
{{- end }}

{{- define "pulse-api.selectorLabels" -}}
app.kubernetes.io/name: {{ include "pulse-api.name" . }}
app.kubernetes.io/instance: {{ .Release.Name }}
{{- end }}

{{- define "pulse-api.serviceAccountName" -}}
{{- if .Values.serviceAccount.create }}
{{- default (include "pulse-api.fullname" .) .Values.serviceAccount.name }}
{{- else }}
{{- default "default" .Values.serviceAccount.name }}
{{- end }}
{{- end }}

{{- define "pulse-api.imageTag" -}}
{{- .Values.image.tag | default .Chart.AppVersion }}
{{- end }}

{{- define "pulse-api.image" -}}
{{- printf "%s:%s" .Values.image.repository (include "pulse-api.imageTag" .) }}
{{- end }}
