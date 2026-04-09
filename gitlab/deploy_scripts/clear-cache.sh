#!/bin/bash

# Colours for error indication

GREEN='\033[32m'
RED='\033[31m'
NC='\033[0m'

# Check env and substitute job IDs
case "$DEPLOY_ENV" in
    dev)
        JOB_ID=dae7d666-b35e-442c-a788-110dc8754884
        ;;
    dev2)
        JOB_ID=498bc0b3-9b88-462e-b4b8-f6fe66e88a4f
        ;;
    test)
        JOB_ID=453d4d08-e41a-4993-a2dd-ed2ffae369ba
        ;;
    preprod)
        JOB_ID=cbf097fe-1990-4fd5-bffe-8d7b7a8d0e9f
        ;;
    *)
        echo "ENV is not valid. No JOB_ID set."
        exit 1
        ;;
esac

echo "ENV: $DEPLOY_ENV, JOB_ID: $JOB_ID"

# Condition for single or double dispatcher.

if [[ "$DEPLOY_ENV" == "dev" || "$DEPLOY_ENV" == "dev2" ]]; then
    EXECUTION_RESPONSE=$(curl --location 'https://rundeck-aws.domain.com/api/48/job/'${JOB_ID}'/run?filter=name%3A%20dis1-tenant_name-'${DEPLOY_ENV}'' \
      --header 'Accept: application/json' \
      --header 'Content-Type: application/json' \
      --header 'X-Rundeck-Auth-Token: '$RUNDECK_TOKEN'' \
      --data '{ "options": {"cache_dir":"/content/cache/data"}}')
    echo $EXECUTION_RESPONSE | jq -r '.status'
else  
    # test and preprod do not need to specify nodes
    EXECUTION_RESPONSE=$(curl --location 'https://rundeck-aws.domain.com/api/48/job/'${JOB_ID}'/run' \
      --header 'Accept: application/json' \
      --header 'Content-Type: application/json' \
      --header 'X-Rundeck-Auth-Token: '$RUNDECK_TOKEN'' \
      --data '{ "options": {"cache_dir":"/content/cache/data"}}')
    echo $EXECUTION_RESPONSE | jq -r '.status'
fi

status=$(echo "$EXECUTION_RESPONSE" | jq -r '.status')

if [[ "$status" != "running" ]]; then
    echo -e "${RED}error${NC}"
    exit 1
else
    echo -e "${GREEN}Status is running${NC}"
fi

# Clear CloudFlare cache.

EXECUTION_RESPONSE=$(curl -v --location 'https://rundeck-aws.domain.com/api/48/job/573fadad-4e5d-4a94-bf21-26d9091a0b73/run' \
  --header 'Accept: application/json' \
  --header 'Content-Type: application/json' \
  --header 'X-Rundeck-Auth-Token: '$RUNDECK_TOKEN'' \
  --data '{ "options": {"env":"'$DEPLOY_ENV'"}}}')
echo $EXECUTION_RESPONSE

status=$(echo "$EXECUTION_RESPONSE" | jq -r '.status')

if [[ "$status" != "running" ]]; then
    echo -e "${RED}Error occured - please check the curl output.${NC}"
    exit 1
else
    echo -e "${GREEN}Status is running${NC}"
fi

exit 0