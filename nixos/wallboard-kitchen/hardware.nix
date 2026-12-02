# What `nixos-generate-config --no-filesystems` found on the Beelink SER5
# (Ryzen 5 5560U). Filesystems are in disk.nix.
{ config, lib, modulesPath, ... }:

{
  imports = [ (modulesPath + "/installer/scan/not-detected.nix") ];

  boot.initrd.availableKernelModules = [ "nvme" "xhci_pci" "usbhid" "usb_storage" "sd_mod" ];
  boot.kernelModules = [ "kvm-amd" ];

  # The touch overlay (aaec:c021) resets itself about every two seconds while
  # nothing reads it, and Linux reads a HID device only once something opens
  # it. Windows always does. HID_QUIRK_ALWAYS_POLL (0x400) makes the kernel
  # read it from the moment it connects, so touch never depends on the
  # session being up. Found on the installer on 2026-12-02.
  boot.kernelParams = [ "usbhid.quirks=0xaaec:0xc021:0x400" ];

  nixpkgs.hostPlatform = "x86_64-linux";

  # amdgpu, the Realtek Ethernet and the CPU microcode all need it.
  hardware.enableRedistributableFirmware = true;
  hardware.cpu.amd.updateMicrocode = config.hardware.enableRedistributableFirmware;
}
