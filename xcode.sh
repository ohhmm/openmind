#!/bin/sh
# Open Xcode, or its Mac App Store page when Xcode is not installed.
if open -a Xcode "$@"; then
    true
else
    open 'macappstore://apps.apple.com/app/xcode/id497799835'
fi
