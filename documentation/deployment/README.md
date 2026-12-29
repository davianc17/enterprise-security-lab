# Rebuild runbook

Follow these stages on operator-controlled VMs. A clean rebuild from this guide is pending. Record versions, elapsed time, deviations and evidence against the repository commit.

1. [Prepare VMware and guest networking](01-platform.md)
2. [Establish identity, workstation policy and shares](02-windows.md)
3. [Install Wazuh and validate the telemetry path](03-wazuh.md)
4. [Run acceptance checks and publish a sanitized summary](../../testing/acceptance/README.md)

Use the [topology](../../architecture/network-design.md) for addresses. Obtain installation media and packages from authorized vendor sources and record builds, artifact hashes and how authenticity was verified. Keep credentials, raw logs, VM images and recovery material outside Git. Run guest networking and domain changes from the VM console. Record recovery points before major stages and plan coordinated recovery of domain-dependent VMs.
