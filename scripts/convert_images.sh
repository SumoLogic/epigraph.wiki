#!/bin/bash

format="svg"
# format="png"

umlet_warn_issued=false
dot_warn_issued=false

srcs=`find -s . -type f -path "*img_src*"`

for src in $srcs; do
  dir="${src%/*}"
  file="${src##*/}"

  ext="${src##*.}"

  dest_file="${file%.*}.$format"
  dest_dir="${dir%/*}/img"
  dest="$dest_dir/$dest_file"

  mkdir -p "$dest_dir"

  if [[ $dest -nt $src ]]; then
    echo "skipping '$src' because '$dest' is newer"
  else
    echo "Converting '$src'"

    case $ext in
      "uxf") # umlet
        if [ -f ~/Umlet/umlet.jar ]; then
          java -jar ~/Umlet/umlet.jar -action=convert -format=$format -filename="$src" -output="$dest"
        else
          if [ $umlet_warn_issued = false ]; then
            echo "Umlet not found in ~/Umlet. Please download it from http://www.umlet.com/changes.htm (standalone) and upack to your home folder"
            umlet_warn_issued=true
          fi
        fi
        ;;

      "dot") # graphviz dot
        dot_path=$(which dot)
        if [ -x "$dot_path" ] ; then
          dot -T$format -o"$dest" "$src"
        else
          if [ $dot_warn_issued = false ]; then
            echo "'dot' not found. Please install it, e.g. 'brew install graphviz'"
            dot_warn_issued=true
          fi
        fi
        ;;

      *)
        echo "don't know how to process '$src'"
        ;;
    esac
  fi

done
