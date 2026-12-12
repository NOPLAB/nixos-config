{ ... }:

{
  # FTDI USB-シリアル変換器（近藤 ICS 用 RS-485 など）の受信待ちを 16 ms から 1 ms にする。
  # 既定値のままだとサーボとの 1 往復が約 16 ms になり、計測ループが約 50 Hz に制限される。
  services.udev.extraRules = ''
    ACTION=="add", SUBSYSTEM=="usb-serial", DRIVER=="ftdi_sio", ATTR{latency_timer}="1"
  '';
}
