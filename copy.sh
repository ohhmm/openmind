#!/usr/bin/env bash

source_dir=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
cp $source_dir/*.sh $source_dir/*.txt .