#!/bin/sh
exec git -C `dirname "$0"` push origin HEAD:refs/heads/$@