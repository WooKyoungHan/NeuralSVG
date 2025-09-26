#!/usr/bin/env bash
set -euo pipefail

# 모델/데이터 디렉토리 기본값 (환경변수로 덮을 수 있음)
: "${MODEL_DIR:=/home/cjss7894/models}"
: "${DATASET_DIR:=/data/cjss7894/load}"

BASE_IMAGE_WITH_TAG="docker.io/mwkl/diffvg:latest"
USER_IMAGE_TAG="${BASE_IMAGE_WITH_TAG}-$(whoami)"

USER_ID=$(id -u)
GROUP_ID=$(id -g)
USER_NAME=$(id -un)
GROUP_NAME=$(id -gn)

# 1) 베이스 이미지 가져오기
docker pull "${BASE_IMAGE_WITH_TAG}"

# 2) 사용자 이미지 빌드 (docker/Dockerfile.user 사용)
docker build \
  --build-arg BASE_IMAGE_WITH_TAG="${BASE_IMAGE_WITH_TAG}" \
  --build-arg USER_ID="${USER_ID}" \
  --build-arg USER_NAME="${USER_NAME}" \
  --build-arg GROUP_ID="${GROUP_ID}" \
  --build-arg GROUP_NAME="${GROUP_NAME}" \
  -t "${USER_IMAGE_TAG}" \
  -f docker/Dockerfile.user .

# 3) 실행
docker run --rm -it --gpus all \
  --name diffvg-"${USER_NAME}" --net=host \
  --security-opt seccomp=unconfined --cap-add SYS_PTRACE \
  --ipc=host --ulimit memlock=-1 --ulimit stack=67108864 \
  -e HF_DATASETS_CACHE=/datasets/.cache/hf \
  -v "$(pwd)":/workspace \
  -v "${MODEL_DIR}":/models \
  -v "${DATASET_DIR}":/datasets \
  "${USER_IMAGE_TAG}" \
  bash

# 참고) 파일 소유권을 호스트 유저로 고정하려면 run에 아래 옵션을 추가:
#   -u ${USER_ID}:${GROUP_ID}
# 단, 그 경우 컨테이너 내 apt 설치 같은 루트 작업은 불가.
