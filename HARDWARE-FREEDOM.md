# Hardware freedom policy

**Could the owner still install, run, maintain and recover their own firmware if the seller went out of business tomorrow?**

Every appliance seeking official KiloBaud Internet approval must pass this test. This policy governs [voluntary hardware approval](BRANDING.md) only. It adds no condition to running, modifying, selling or redistributing GPL-covered software.

## What owners must be able to do

1. **Build an image.** Publish the source for the shipped open-source software and modifications, build instructions, version information, target configuration and image layout needed to build a working replacement. Document any required third-party components and how to obtain or retain them lawfully for offline use.
2. **Control boot.** Provide a documented local way to install and boot an owner-built firmware image, including a replacement operating system compatible with the device. Secure Boot is welcome when the owner can enrol their own key or unlock the device locally. The manufacturer may keep its private signing keys.
3. **Work independently.** Installation, boot and recovery must work without a vendor account, online activation, subscription, paid unlock, approval server, seller-issued unlock token or seller-only equipment. A physical confirmation step is acceptable. Explain any data loss before unlocking.
4. **Keep the hardware usable.** Do not disable Ethernet, USB, serial access or other ordinary features merely because the owner replaced the firmware. Document genuine driver or hardware limitations. Owners remain responsible for choosing compatible software.
5. **Recover locally.** Provide a tested way to restore a known-good image after a failed update. Make the instructions, recovery tools and necessary files available for owners to keep offline. No ongoing vendor support for modified firmware is required by this policy.

## What may remain proprietary

Sellers may retain their circuit schematics, PCB layouts, enclosure designs and manufacturing details. A fixed first-stage bootloader is acceptable if it permits the owner to boot and recover an independently built operating system. An appliance that only lets the owner edit a script or install an application fails this policy.

## Evidence for each model

Provide the hardware revision, firmware version, public documentation, source and build locations, recovery procedure and a test report. An independent reviewer should be able to repeat the following checks on a retail unit.

1. Save the documented materials and tools locally. Disconnect the test setup from the Internet.
2. Build a compatible image with an identifiable change to the kernel or root filesystem. Use a local unlock or owner-controlled signing key if needed.
3. Install the image, power-cycle and verify the change survived. Confirm Ethernet, USB and the serial dial-up path work with the appropriate drivers.
4. Demonstrate local recovery from a non-booting test image using a documented, reversible test procedure on a suitable review unit. Restore a known-good image and verify it boots.
5. Record the steps, image hashes, observations and limitations. Redact credentials, private keys and personal identifiers.

A report that only demonstrates an official vendor update is insufficient. Approval applies to the product and versions identified in writing.
