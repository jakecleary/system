{ ... }:
{
  # Workload machine (8 cores / 16 GB): give the container VM more room.
  services.colima.profiles.default.settings = {
    cpu = 6;
    memory = 10;
    disk = 300;
  };
}
