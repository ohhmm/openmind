#!/bin/sh
SCRIPT_DIR=`dirname "$0"`
git -C "$SCRIPT_DIR" symbolic-ref --quiet --short HEAD
