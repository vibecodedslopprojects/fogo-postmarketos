#!/bin/sh

# Load the ILITEK touchscreen driver early so that it can request the
# ILITEK_FW firmware from the initramfs and be usable in the debug shell.
modprobe ilitek_v3_mmi
