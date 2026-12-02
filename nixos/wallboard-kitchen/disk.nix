# The Wallboard's one disk, declared so a wipe and an install give the same
# layout every time. No encryption: it must boot unattended.
{
  disko.devices.disk.main = {
    type = "disk";
    # By serial, so a USB stick left plugged in can never be the target.
    device = "/dev/disk/by-id/nvme-PCIe_SSD_BE77073803FF00660242";
    content = {
      type = "gpt";
      partitions = {
        ESP = {
          size = "1G";
          type = "EF00";
          content = {
            type = "filesystem";
            format = "vfat";
            mountpoint = "/boot";
            mountOptions = [ "umask=0077" ];
          };
        };
        root = {
          size = "100%";
          content = {
            type = "filesystem";
            format = "ext4";
            mountpoint = "/";
          };
        };
      };
    };
  };
}
