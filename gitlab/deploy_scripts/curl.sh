#!/bin/bash

## Parameters to receive
AEM_DEV_LOGIN=$1
AEM_DEV_PASSWORD=$2
ARTIFACT=$3
INSTANCE=$4
RUN=0

echo INSTALLING on "$INSTANCE" artifact "$ARTIFACT"
PACKAGE=$(echo ${ARTIFACT} | sed -e 's/-.*$//')
curl -s -k -S -o install$RUN.log -f -u $AEM_DEV_LOGIN:$AEM_DEV_PASSWORD -F file=@$ARTIFACT -F name=$PACKAGE -F force=true -F install=true $INSTANCE/crx/packmgr/service.jsp?cmd=install
RET_CODE=${?}
if [ ${RET_CODE} -eq 0 ]; then
  if ! grep -qF "<status code=\"200\"" install$RUN.log; then
    echo INSTALLATION on "$INSTANCE" FAILED 1>&2
    cat install$RUN.log 1>&2
    exit 1
  fi
else
  echo INSTALLATION on "$INSTANCE" FAILED 1>&2
  if test -f install$RUN.log; then
    cat install$RUN.log 1>&2
  fi
  exit 1
fi
