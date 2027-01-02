{ ... }:

{
  # Also enables the driver on Wayland
  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    open = true; # RTX 50 series only works with the open kernel modules
    modesetting.enable = true;

    # Preserves VRAM across suspend
    powerManagement.enable = true;
    # Powers the dGPU off when idle
    powerManagement.finegrained = true;

    prime = {
      offload.enable = true;
      offload.enableOffloadCmd = true;
      # Decimal, and can shift when PCIe devices are added or removed
      amdgpuBusId = "PCI:194:0:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };
}
