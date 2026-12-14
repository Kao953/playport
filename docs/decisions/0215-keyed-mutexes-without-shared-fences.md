# 0215 — A keyed mutex can have no shared fence

**Status** Implemented 2026-12-14. Host checks only.

## Context

PUKEY GODDESS SHOT TRICK (4150720) reached its first Vulkan frame 9.86 seconds
after launch in report 20261214-113053. The 24 GiB hold from [0214](0214-pukey-uses-a-24-gib-arena.md)
was mapped successfully. Thread 00f4 then raised c0000005 reading 0x28 at
`d3d11.dll+0x16fd88` in the ARM64EC DXVK build shipped in IPA 6950e1b6.
The faulting load is in `DxvkKeyedMutex::AcquireSync`, reading the semaphore
from an absent fence. The saved entry at RVA 0xbb448 is the corresponding
D3D11 AcquireSync wrapper.

DXVK exports the global mutex and synchronization handles separately.
When the platform cannot export the Vulkan semaphore, the texture can
carry a KMT mutex but no synchronization handle. A device opening it
then has no fence. A timeline private to the creator cannot track
releases on the other device.

## Decision

DXVK patch 0008 keeps D3DKMT keyed ownership, key matching and timeouts.
When a new non-NT mutex has no global fence handle the creator drops the
private fence. Both participants skip timeline waits and signals when
they have no fence and publish zero as the fence value. D3D11 already
waits for use of the image to finish before releasing ownership.
A shared timeline still uses Vulkan waits and signals. Export of an NT
handle requiring three objects rejects a missing sync object.

This affects shared keyed textures on DXVK across titles. DXMT is unchanged.

## Checks

A host harness compiled the patched acquire and release methods with
stand-ins for D3DKMT and Vulkan. With and without a shared timeline it
checked 512 handoffs each, wrong keys, contention, duplicate acquisition
and duplicate release. Only the shared case issued timeline operations.
The harness cannot exercise device GPU ordering or video playback.
