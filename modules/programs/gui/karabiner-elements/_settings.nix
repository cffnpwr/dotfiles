{
  global = {
    show_in_menu_bar = false;
  };
  profiles = [
    {
      name = "Default profile";
      selected = true;
      virtual_hid_keyboard = {
        keyboard_type_v2 = "ansi";
      };
      complex_modifications = {
        parameters = {
          "basic.to_if_alone_timeout_milliseconds" = 200;
          "basic.to_if_held_down_threshold_milliseconds" = 200;
        };
        rules = [
          {
            description = "右Command: タップでかな(lang1)、長押しで右Command";
            manipulators = [
              {
                type = "basic";
                from = {
                  key_code = "right_command";
                  modifiers = {
                    optional = [
                      "any"
                    ];
                  };
                };
                to = [
                  {
                    key_code = "right_command";
                  }
                ];
                to_if_alone = [
                  {
                    key_code = "japanese_kana";
                  }
                ];
                parameters = {
                  "basic.to_if_alone_timeout_milliseconds" = 200;
                };
              }
            ];
          }
          {
            description = "左Command: タップで英数(lang2)、長押しで左Command";
            manipulators = [
              {
                type = "basic";
                from = {
                  key_code = "left_command";
                  modifiers = {
                    optional = [
                      "any"
                    ];
                  };
                };
                to = [
                  {
                    key_code = "left_command";
                  }
                ];
                to_if_alone = [
                  {
                    key_code = "japanese_eisuu";
                  }
                ];
                parameters = {
                  "basic.to_if_alone_timeout_milliseconds" = 200;
                };
              }
            ];
          }
          {
            description = "fnレイヤ: fn併用でファンクションキーをメディア機能に変換";
            manipulators = [
              {
                type = "basic";
                from = {
                  key_code = "f1";
                  modifiers = {
                    mandatory = [
                      "fn"
                    ];
                  };
                };
                to = [
                  {
                    apple_vendor_keyboard_key_code = "brightness_down";
                  }
                ];
              }
              {
                type = "basic";
                from = {
                  key_code = "f2";
                  modifiers = {
                    mandatory = [
                      "fn"
                    ];
                  };
                };
                to = [
                  {
                    apple_vendor_keyboard_key_code = "brightness_up";
                  }
                ];
              }
              {
                type = "basic";
                from = {
                  key_code = "f3";
                  modifiers = {
                    mandatory = [
                      "fn"
                    ];
                  };
                };
                to = [
                  {
                    apple_vendor_keyboard_key_code = "mission_control";
                  }
                ];
              }
              {
                type = "basic";
                from = {
                  key_code = "f4";
                  modifiers = {
                    mandatory = [
                      "fn"
                    ];
                  };
                };
                to = [
                  {
                    apple_vendor_keyboard_key_code = "spotlight";
                  }
                ];
              }
              {
                type = "basic";
                from = {
                  key_code = "f5";
                  modifiers = {
                    mandatory = [
                      "fn"
                    ];
                  };
                };
                to = [
                  {
                    consumer_key_code = "dictation";
                  }
                ];
              }
              {
                type = "basic";
                from = {
                  key_code = "f6";
                  modifiers = {
                    mandatory = [
                      "fn"
                    ];
                  };
                };
                to = [
                  {
                    generic_desktop = "do_not_disturb";
                  }
                ];
              }
              {
                type = "basic";
                from = {
                  key_code = "f7";
                  modifiers = {
                    mandatory = [
                      "fn"
                    ];
                  };
                };
                to = [
                  {
                    consumer_key_code = "rewind";
                  }
                ];
              }
              {
                type = "basic";
                from = {
                  key_code = "f8";
                  modifiers = {
                    mandatory = [
                      "fn"
                    ];
                  };
                };
                to = [
                  {
                    consumer_key_code = "play_or_pause";
                  }
                ];
              }
              {
                type = "basic";
                from = {
                  key_code = "f9";
                  modifiers = {
                    mandatory = [
                      "fn"
                    ];
                  };
                };
                to = [
                  {
                    consumer_key_code = "fast_forward";
                  }
                ];
              }
              {
                type = "basic";
                from = {
                  key_code = "f10";
                  modifiers = {
                    mandatory = [
                      "fn"
                    ];
                  };
                };
                to = [
                  {
                    consumer_key_code = "mute";
                  }
                ];
              }
              {
                type = "basic";
                from = {
                  key_code = "f11";
                  modifiers = {
                    mandatory = [
                      "fn"
                    ];
                  };
                };
                to = [
                  {
                    consumer_key_code = "volume_decrement";
                  }
                ];
              }
              {
                type = "basic";
                from = {
                  key_code = "f12";
                  modifiers = {
                    mandatory = [
                      "fn"
                    ];
                  };
                };
                to = [
                  {
                    consumer_key_code = "volume_increment";
                  }
                ];
              }
            ];
          }
          {
            description = "Caps Lock: 内蔵キーボードでは左Control";
            manipulators = [
              {
                type = "basic";
                from = {
                  key_code = "caps_lock";
                  modifiers = {
                    optional = [
                      "any"
                    ];
                  };
                };
                to = [
                  {
                    key_code = "left_control";
                  }
                ];
                conditions = [
                  {
                    type = "device_if";
                    identifiers = [
                      {
                        is_built_in_keyboard = true;
                      }
                    ];
                  }
                ];
              }
            ];
          }
        ];
      };
    }
  ];
}
