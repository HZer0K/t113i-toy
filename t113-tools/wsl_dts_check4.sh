#!/bin/bash
echo "--- sdc0 node (1230) ---"; sed -n '1230,1260p' /tmp/bd2.txt
echo "--- sdc1 node (1257) ---"; sed -n '1257,1290p' /tmp/bd2.txt
echo "--- sdc2 node (1192) ---"; sed -n '1192,1230p' /tmp/bd2.txt
