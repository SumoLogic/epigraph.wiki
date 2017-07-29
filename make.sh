#!/usr/bin/env bash

scripts/convert_images.sh

# Generate TOC
# scripts/gh-md-toc schema/schema-language.md | tail -n +5 | sed -e :a -e '$d;N;2,2ba' -e 'P;D' > schema/_Sidebar.md
# generates broken formatting :(
