# Hardware

This repository targets one specific Fairphone 3 configuration:

| Part | Component |
|------|-----------|
| SoC | Qualcomm SDM632 (msm8953), aarch64 |
| Rear camera | Samsung **S5KGM1SP** (4000x3000; a 1920x1080 mode is added) |
| Front camera | Samsung **S5K4H7YX** (1440x1080, upright via VDIG) |
| Audio amplifier | **AW8898** |
| Modem | stock Qualcomm modem firmware in the `modem` partition |

The FP3+ variant with a different audio amplifier (TAS2557) and phones whose
cameras were replaced with a different sensor are **not** covered. Flashing
this image on such a device will boot, but the camera and/or audio may not
work.

The image does not write `modem`, `vendor` or `persist`. If any of those have
been erased or replaced, restore the stock firmware first: the proximity
sensor's near threshold and the modem firmware come from there.

The proximity near level (`1570`) in `overlay/sensors/90-fp3-proximity.rules`
is the factory calibration read from `/persist/sensors/sns.reg` on the
reference unit. It is a good default; units with a very different calibration
may need it adjusted.
