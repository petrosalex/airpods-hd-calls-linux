# HD calls with AirPods on Linux

Calls through AirPods Max on Linux with a clear microphone: AAC-ELD at 64 kHz in both directions, instead of mSBC at 16 kHz or
CVSD at 8 kHz. This is Apple's own call codec (HFP codec 256), and it works on the H1 chip.

The switch is automatic. When an app opens the microphone, the headphones move to the call codec, and when it closes they go back
to stereo AAC.

## Is it for you?

| | |
|---|---|
| Works | AirPods Max with Lightning (A2096, H1), a real call, both directions |
| Not needed | AirPods Pro 2 (A2698) and other H2 models, see below |
| Tested on | Ubuntu 26.04, kernel 7.0.0-48, PipeWire 1.6.2, WirePlumber 0.5.13, Intel AX211 |

Other AirPods may work if they offer codec 256. Reconnect them while this runs, and look for `256` in the list:

```sh
sudo btmon | grep --line-buffered -a 'AT+BAC'
```

**If your AirPods have the H2 chip, you do not need this.** They can send the microphone over Apple's own channel while music stays in
stereo AAC. [MagicPods](https://github.com/steam3d/MagicPodsCore) does it on Linux, look for the high-resolution microphone. It was
checked here with AirPods Pro 2. With firmware from 2023 the microphone stayed silent, and after updating them through an iPhone it
worked. The H1 chip in AirPods Max does not answer on that channel.

**Playback is mono during a call.** That is how this codec works. Stereo returns when the call ends.

## Install (Ubuntu)

You need Docker, `linux-headers` for your kernel and about 1.5 GB of free space for the build.

```sh
git clone https://github.com/petrosalex/airpods-hd-calls-linux
cd airpods-hd-calls-linux
./install.sh
```

Then reboot. For music in AAC, also install `libspa-0.2-modules-extra`.

- **Secure Boot** must be off, or sign the module yourself. Otherwise the kernel will not load it.
- **After a kernel or PipeWire update** run `./install.sh` again. Until then a check before WirePlumber starts puts calls back on mSBC.
- **To remove everything:** `./uninstall.sh` and reboot.

This replaces the kernel's Bluetooth module with a rebuilt one. Use it at your own risk.

On other distributions, apply the two files in [`patches`](patches) to your kernel and PipeWire.

## What was wrong

**Kernel.** For this codec the headphones reject the usual eSCO T2 parameters with status 0x20, because of retransmission effort
0x02. Linux then falls back to T1 with 30 byte packets, which cuts every 60 byte frame in two. The codec has no sync word, so the
headphones stay silent. The same parameters with effort 0x01 are accepted. The patch adds that attempt between the two, one line.
Devices that accept the first attempt are not affected.

**PipeWire.** It does not know codec 256. The patch adds the codec by Pauli Virtanen from
[merge request 2396](https://gitlab.freedesktop.org/pipewire/pipewire/-/merge_requests/2396), which was closed without merging,
with these changes:

- works with `fdk-aac-free`, which rejects the SBR option
- finds frame boundaries itself, since the received stream can start in the middle of a frame
- 54 kbit/s instead of 60, with the real frame length declared; near 62 kbit/s the sound crackles

64 kHz is the sample rate. At 54 kbit/s the encoder passes audio up to about 10.5 kHz.

## Notes for people who want stereo

AirPods Max also offer codec 128, listed elsewhere as stereo. What is known so far:

- They accept it only if the computer has Apple's vendor ID: `DeviceID = bluetooth:004C:0000:0000` in `/etc/bluetooth/main.conf`.
- The channel opens only at 16000 bytes/s, with the old Setup Synchronous Connection command (0x0428), and needs USB altsetting 2.
- Every 15 ms the headphones send `[n][0x76][118 bytes of 0x55]`, `[n+1][0x3a][58 bytes]`, `[n+2][0x3a][58 bytes]`. The 58 byte
  frames are the microphone, the same AAC-ELD as in codec 256.
- **Nobody has heard playback yet.** Mono and stereo AAC-ELD, with and without SBR, are accepted but silent.

An HCI log of an iPhone or a Mac calling through AirPods Max would probably answer it. If you have one, please open an issue.

## Credits

- Codec: Pauli Virtanen. Rebase to PipeWire 1.6 and the 54 kbit/s finding: [tjwise99](https://github.com/tjwise99/WiseOS/pull/48).
- The eSCO fix, the frame search and the codec 128 notes were worked out by the repository owner, who did the listening, together
  with Claude, an AI model by Anthropic.

The kernel patch is GPL-2.0, like the kernel. The PipeWire patch and the scripts are MIT.
