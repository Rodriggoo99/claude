#!/bin/bash
# Último recurso para correr algo pesado NO MAC sem o aquecer: núcleos de eficiência + prioridade mínima + 2 threads.
#   bash mac-leve.sh comando args...
# (Preferir sempre a cloud: ver README.md.)
export FFREPORT= OMP_NUM_THREADS=2 WORKERS=1
exec taskpolicy -b nice -n 19 "$@"
