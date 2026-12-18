#!/system/bin/sh
DETOXGMS=0
if [ -f "$MODDIR/persist.prop" ]; then
  awk -F= '/^[a-zA-Z0-9_.-]+=/{print $1}' "$MODDIR/persist.prop" | while read -r prop; do
    resetprop -p --delete "$prop" >/dev/null 2>&1
  done
fi
for prop in persist.sys.oplus.gps.intermediatePosReport persist.sys.oplus.gps.intermediatePosAccThres persist.sys.oplus.f2fstune; do
  resetprop -p --delete "$prop" >/dev/null 2>&1
done
for h in /data/adb/modules/*/system/etc/hosts /data/adb/modules/*/root/system/etc/hosts; do
  [ -f "$h" ] && sed -i "/^# BEGIN $MODID$/,/^# END $MODID$/d" "$h"
done
for f in /data/oplus/os/battery/not_restrict.xml /data/oplus/os/battery/notify_whitelist.xml /data/oplus/os/battery/startinfo_white.xml /data/oplus/os/startup/sys_startup_v3_config_list.xml /data/oplus/os/startup/autostart_white_list.txt /data/oplus/os/startup/associate_white_list.txt /data/oplus/os/config/systemConfigList.xml /data/oplus/os/bpm/sys_elsa_config_list.xml; do
  if [ -f "${f}.${MODID}.bak" ]; then
    cat "${f}.${MODID}.bak" > "$f" && rm -f "${f}.${MODID}.bak"
    if [ -f "${f}.${MODID}.meta" ]; then
      read -r ug perm con < "${f}.${MODID}.meta"
      [ -n "$ug" ] && chown "$ug" "$f" 2>/dev/null
      [ -n "$perm" ] && chmod "$perm" "$f" 2>/dev/null
      [ -n "$con" ] && [ "$con" != "?" ] && chcon "$con" "$f" 2>/dev/null
      rm -f "${f}.${MODID}.meta"
    fi
  fi
done
STATE="/data/adb/.${MODID}-state"
if [ -f "$STATE" ]; then
  while read -r kind a b c; do
    case "$kind" in
      SETTING)
        if [ "$b" = "null" ] || [ -z "$b" ]; then
          settings delete global "$a" >/dev/null 2>&1
        else
          settings put global "$a" "$b" >/dev/null 2>&1
        fi
        ;;
      SYS_SETTING)
        if [ "$b" = "null" ] || [ -z "$b" ]; then
          settings delete system "$a" >/dev/null 2>&1
        else
          settings put system "$a" "$b" >/dev/null 2>&1
        fi
        ;;
      DECONF)
        cmd device_config clear_override "${a%/*}" "${a#*/}" >/dev/null 2>&1
        if [ "$b" = "null" ] || [ -z "$b" ]; then
          cmd device_config delete "${a%/*}" "${a#*/}" >/dev/null 2>&1
        else
          cmd device_config put "${a%/*}" "${a#*/}" "$b" >/dev/null 2>&1
        fi
        ;;
      PKG_ENABLE)
        pm enable --user 0 "$a" >/dev/null 2>&1
        ;;
      COMP)
        pm default-state "$a" >/dev/null 2>&1
        ;;
      BUCKET)
        am set-standby-bucket --user 0 "$a" "$b" >/dev/null 2>&1
        ;;
      APPOP)
        cmd appops set --uid "$a" "$b" "$c" >/dev/null 2>&1
        ;;
      GMS_COMP)
        [ "$DETOXGMS" = "1" ] && pm default-state "$a" >/dev/null 2>&1
        ;;
      GMS_PERM)
        [ "$DETOXGMS" = "1" ] && pm grant "$a" "$b" >/dev/null 2>&1
        ;;
      GMS_BUCKET)
        [ "$DETOXGMS" = "1" ] && am set-standby-bucket --user 0 "$a" "$b" >/dev/null 2>&1
        ;;
      GMS_APPOP)
        [ "$DETOXGMS" = "1" ] && cmd appops set --uid "$a" "$b" "$c" >/dev/null 2>&1
        ;;
      GMS_DECONF)
        if [ "$DETOXGMS" = "1" ]; then
          cmd device_config clear_override "${a%/*}" "${a#*/}" >/dev/null 2>&1
          if [ "$b" = "null" ] || [ -z "$b" ]; then
            cmd device_config delete "${a%/*}" "${a#*/}" >/dev/null 2>&1
          else
            cmd device_config put "${a%/*}" "${a#*/}" "$b" >/dev/null 2>&1
          fi
        fi
        ;;
      IDLE)
        case "$a" in
          sys) cmd deviceidle sys-whitelist +"$b" >/dev/null 2>&1 ;;
          exc) cmd deviceidle except-idle-whitelist +"$b" >/dev/null 2>&1 ;;
          usr) cmd deviceidle whitelist +"$b" >/dev/null 2>&1 ;;
        esac
        ;;
    esac
  done < "$STATE"
  rm -f "$STATE"
fi
if [ -f $INFO ]; then
  while read LINE; do
    if [ "$(echo -n $LINE | tail -c 1)" == "~" ]; then
      continue
    elif [ -f "$LINE~" ]; then
      mv -f $LINE~ $LINE
    else
      rm -f $LINE
      while true; do
        LINE=$(dirname $LINE)
        [ "$(ls -A $LINE 2>/dev/null)" ] && break 1 || rm -rf $LINE
      done
    fi
  done < $INFO
  rm -f $INFO
fi
rm "$0"
