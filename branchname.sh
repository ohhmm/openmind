#!/bin/sh
SCRIPT_DIR=`dirname "$0"`
exec git -C "$SCRIPT_DIR" symbolic-ref --quiet --short HEAD
