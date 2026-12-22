{{- if has "g4-tower" .Node.Classes -}}
customization:
  systemExtensions:
    officialExtensions:
      - siderolabs/intel-ucode
      - siderolabs/i915
{{- else if has "rockpi-5b" .Node.Classes -}}
overlay:
  image: siderolabs/sbc-rockchip
  name: rock5b
customization:
  systemExtensions:
    officialExtensions:
      - siderolabs/realtek-firmware
{{- else if has "raspberrypi-4b" .Node.Classes -}}
overlay:
  image: siderolabs/sbc-raspberrypi
  name: rpi_generic
{{- else -}}
{{- /* Not a valid schematic key, so a node without a known class fails to render. */}}
nodeHasNoSchematicClass: true
{{- end }}
