# 03 — Self-hosted Wazuh and telemetry

1. Confirm the supported installer for the exact central component version and build. The [installation record](../siem-deployment.md) reports Wazuh 5.0.0. Use the vendor's [quickstart](https://documentation.wazuh.com/current/quickstart.html) and record the release, installation method, exact artifacts, and any deviations.
2. Deploy manager, indexer and dashboard on SIEM-01. Record effective listeners, interfaces, routes and firewall scopes. Confirm that dashboard HTTPS is reachable from the intended host, document its certificate trust and keep initial administrator material private. Rotate initial dashboard credentials as in the build record.
3. Obtain matching, integrity-verified agent packages and stage them offline to isolated DC-01, WS-01 and LINUX-01. Record enrollment configuration and effective manager address and ports. Use SIEM-01's CorpLab interface for agent traffic. Verify expected identities, agent versions and recent reporting in the dashboard.
4. Confirm Windows Security and Linux authentication collection. Configure the WS-01 agent to collect `Microsoft-Windows-PowerShell/Operational` after enabling script block logging. Configure real-time FIM on a dedicated scratch directory on LINUX-01. Validate agent configuration before any operator-initiated service restart.
5. Record clock source and offset, then perform the [operator acceptance procedures](../../testing/acceptance/README.md). Record the event and finding identifiers and both timestamp types. Export selected findings manually and retain raw exports privately.

[Wazuh Indexer installation guide](https://documentation.wazuh.com/current/installation-guide/wazuh-indexer/index.html)
