param([Parameter(Mandatory)][string]$Program)

# Read only. A pinned slot must stay covered when Windows changes profiles.
$ErrorActionPreference = 'Stop'
$policy = New-Object -ComObject HNetCfg.FwPolicy2
$active = [int]$policy.CurrentProfileTypes
$tcp = 0
$udp = 0
foreach ($rule in $policy.Rules) {
    if ($rule.ApplicationName -ne $Program -or -not $rule.Enabled -or
        $rule.Direction -ne 1 -or $rule.Action -ne 0 -or
        $rule.LocalAddresses -ne '*' -or $rule.RemoteAddresses -ne '*' -or
        $rule.InterfaceTypes -ne 'All' -or $rule.Interfaces -or $rule.ServiceName) { continue }
    if ($rule.Protocol -ne 256 -and ($rule.LocalPorts -ne '*' -or $rule.RemotePorts -ne '*')) { continue }
    if ($rule.Protocol -in 6,256) { $tcp = $tcp -bor $rule.Profiles }
    if ($rule.Protocol -in 17,256) { $udp = $udp -bor $rule.Profiles }
}
if ($active -le 0 -or ($active -band $tcp -band $udp) -ne $active) {
    throw "Stopped before launch: missing inbound block for $Program on active firewall profiles ($active)."
}
