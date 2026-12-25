{ pkgs, ... }:

{
  # Reduce LLM token use by 60%-90% on common dev commands
  environment.systemPackages = [ pkgs.rtk ];
}
