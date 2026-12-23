colors:
let
  archiveSubtypes = [
    "zip"
    "rar"
    "7z*"
    "tar"
    "gzip"
    "xz"
    "zstd"
    "bzip*"
    "lzma"
    "compress"
    "archive"
    "cpio"
    "arj"
    "xar"
    "ms-cab*"
  ];
  documentSubtypes = [
    "pdf"
    "rtf"
    "epub+zip"
    "msword"
    "ms-excel"
    "ms-powerpoint"
    "ms-project"
    "ms-publisher"
    "ms-visio*"
    "visio"
    "onenote"
    "msonenote"
    "openxmlformats-officedocument.*"
    "oasis.opendocument.*"
  ];
  toApplicationPattern = subtypes: "**/application/{${builtins.concatStringsSep "," subtypes}}";
in
{
  mgr = {
    cwd = {
      fg = colors.fgDark;
      italic = true;
    };
    find_keyword = {
      fg = colors.bgDark;
      bg = colors.orange;
      bold = true;
    };
    find_position = {
      fg = colors.blue2;
      bg = colors.bgInfo;
      bold = true;
    };
    marker_copied = {
      fg = colors.green;
      bg = colors.green;
    };
    marker_cut = {
      fg = colors.red;
      bg = colors.red;
    };
    marker_marked = {
      fg = colors.magenta;
      bg = colors.magenta;
    };
    marker_selected = {
      fg = colors.blue;
      bg = colors.blue;
    };
    count_copied = {
      fg = colors.bgDark;
      bg = colors.green;
    };
    count_cut = {
      fg = colors.bgDark;
      bg = colors.red;
    };
    count_selected = {
      fg = colors.bgDark;
      bg = colors.blue;
    };
    border_style.fg = colors.borderHighlight;
  };
  tabs = {
    active = {
      fg = colors.black;
      bg = colors.blue;
    };
    inactive = {
      fg = colors.blue;
      bg = colors.fgGutter;
    };
  };
  mode = {
    normal_main = {
      fg = colors.black;
      bg = colors.blue;
      bold = true;
    };
    normal_alt = {
      fg = colors.blue;
      bg = colors.fgGutter;
    };
    select_main = {
      fg = colors.black;
      bg = colors.magenta;
      bold = true;
    };
    select_alt = {
      fg = colors.magenta;
      bg = colors.fgGutter;
    };
    unset_main = {
      fg = colors.black;
      bg = colors.purple;
      bold = true;
    };
    unset_alt = {
      fg = colors.purple;
      bg = colors.fgGutter;
    };
  };
  indicator = {
    parent.bg = colors.bgHighlight;
    current.bg = colors.bgHighlight;
    preview.bg = colors.bgHighlight;
  };
  status = {
    overall = {
      fg = colors.fg;
      bg = colors.bgDark;
    };
    perm_sep.fg = colors.terminalBlack;
    perm_type.fg = colors.blue;
    perm_read.fg = colors.yellow;
    perm_write.fg = colors.red;
    perm_exec.fg = colors.green;
    progress_label = {
      fg = colors.fg;
      bold = true;
    };
    progress_normal = {
      fg = colors.blue0;
      bg = colors.bgHighlight;
    };
    progress_error = {
      fg = colors.error;
      bg = colors.bgHighlight;
    };
  };
  which = {
    border.fg = colors.borderHighlight;
    mask.bg = colors.bgDark;
    cand.fg = colors.cyan;
    rest.fg = colors.blue;
    desc.fg = colors.magenta;
    separator_style.fg = colors.comment;
  };
  confirm = {
    border.fg = colors.blue2;
    title.fg = colors.borderHighlight;
    btn_yes.bg = colors.bgVisual;
  };
  spot = {
    border.fg = colors.borderHighlight;
    title.fg = colors.borderHighlight;
    tbl_col.fg = colors.blue;
    tbl_cell = {
      fg = colors.fg;
      bg = colors.bgVisual;
    };
  };
  notify = {
    title_info.fg = colors.blue2;
    title_warn.fg = colors.yellow;
    title_error.fg = colors.error;
  };
  pick = {
    border.fg = colors.borderHighlight;
    active = {
      fg = colors.fg;
      bg = colors.bgVisual;
    };
    inactive.fg = colors.fg;
  };
  input = {
    border.fg = colors.blue2;
    title.fg = colors.blue2;
    value.fg = colors.purple;
    selected.bg = colors.bgVisual;
  };
  cmp = {
    border.fg = colors.blue2;
    active = {
      fg = colors.fg;
      bg = colors.bgMenuSelection;
    };
    inactive.fg = colors.fg;
  };
  tasks = {
    border.fg = colors.borderHighlight;
    title.fg = colors.borderHighlight;
    hovered = {
      fg = colors.fg;
      bg = colors.bgVisual;
    };
  };
  help = {
    border.fg = colors.borderHighlight;
    chord.fg = colors.green;
    action.fg = colors.magenta;
    hovered.bg = colors.bgHighlight;
  };
  filetype.rules = [
    {
      mime = "**/image/*";
      fg = colors.yellow;
    }
    {
      mime = "**/{audio,video}/*";
      fg = colors.magenta;
    }
    {
      mime = toApplicationPattern archiveSubtypes;
      fg = colors.red;
    }
    {
      mime = toApplicationPattern documentSubtypes;
      fg = colors.cyan;
    }
    {
      mime = "**/text/rtf";
      fg = colors.cyan;
    }
    {
      mime = "vfs/{absent,stale}";
      fg = colors.comment;
    }
    {
      url = "*";
      is = "orphan";
      bg = colors.red;
    }
    {
      mime = "**/application/*exec*";
      fg = colors.green;
    }
    {
      url = "*";
      is = "exec";
      fg = colors.green;
    }
    {
      url = "*";
      is = "dummy";
      bg = colors.red;
    }
    {
      url = "*/";
      is = "dummy";
      bg = colors.red;
    }
    {
      url = "*/";
      fg = colors.blue;
    }
    {
      url = "*";
      fg = colors.fg;
    }
  ];
}
