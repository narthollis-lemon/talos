{{- if or (has "g4-tower" .Node.Classes) (has "g2-mini" .Node.Classes) -}}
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
  # The board's own boot arguments. Talos 1.14 only uses the ones in the image,
  # and the overlay doesn't put them there.
  extraKernelArgs:
    - console=tty0
    - console=ttyS9,115200
    - console=ttyS2,115200
    - cma=128MB
    - sysctl.kernel.kexec_load_disabled=1
    - talos.dashboard.disabled=1
  systemExtensions:
    officialExtensions:
      - siderolabs/realtek-firmware
{{- else if has "raspberrypi-4b" .Node.Classes -}}
overlay:
  image: siderolabs/sbc-raspberrypi
  name: rpi_generic
customization:
  # The board's own boot arguments. Talos 1.14 only uses the ones in the image,
  # and the overlay doesn't put them there.
  extraKernelArgs:
    - console=tty0
    - console=ttyAMA0,115200
    - sysctl.kernel.kexec_load_disabled=1
    - talos.dashboard.disabled=1
{{- else -}}
{{- /* Not a valid schematic key, so a node without a known class fails to render. */}}
nodeHasNoSchematicClass: true
{{- end }}
