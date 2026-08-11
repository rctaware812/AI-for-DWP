Root cause:
- Win11 upgrade removed legacy VPN client.
- Intune did not re-deploy new client due to detection-rule gap.
- No data loss.

Exact action taken:
1. Manually removed stale VPN registry entries under HKLM\SOFTWARE\<vendor>.
2. Force-triggered Intune sync.
3. New VPN client deployed.
4. Split-tunnel config applied.

Config detail:
- Registry cleanup path: HKLM\SOFTWARE\<vendor> (stale VPN entries removed).
- VPN profile/config state after remediation: split-tunnel applied on newly deployed client.

Verification step:
- Confirmed connectivity to all internal subnets.

Preventive action needed:
- Fix Intune detection rule gap so Win11 upgrade/removal scenario reliably triggers automatic re-deployment of the new VPN client.
