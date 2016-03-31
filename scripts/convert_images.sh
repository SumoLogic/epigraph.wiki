#!/bin/bash

# svg is not supported by github: https://github.com/isaacs/github/issues/316
# we can use tricks described here: http://stackoverflow.com/questions/13808020/include-an-svg-hosted-on-github-in-markdown
# once repository is made public (so that svg images can be addressed via rawgithub.com)
# format="svg"

format="png"

umlet_warn_issued=false
dot_warn_issued=false
puml_warn_issued=false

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

      "puml") # PlantUML
        puml_path=$(which plantuml)
        if [ -x "$puml_path" ] ; then
          # plantuml has no built-in headless option, see http://plantuml.com/faq.html
          jar_path=$(cat "$puml_path" | grep java | sed -e 's/.* -jar \(.*\) .*/\1/')
          cmd="cat \"$src\" | java -Djava.awt.headless=true -jar \"$jar_path\" -pipe -t$format > \"$dest\""
          eval $cmd
        else
          if [ $puml_warn_issued = false ]; then
            echo "'plantuml' not found. Please install it, e.g. 'brew install plantuml'"
            puml_warn_issued=true
          fi
        fi
        ;;


      *)
        echo "don't know how to process '$src'"
        ;;
    esac
  fi

done

# vim: set tw=0:
