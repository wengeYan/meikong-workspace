#!/bin/bash
# post-image-littlefs.sh — littlefs 用户数据分区镜像打包
# 改造来源：参考 post-image-yaffs2.sh 结构 + SDK 自带 build/tools/mklittlefs
# （2026-11-29，原厂 post-image-littlefs.sh 未提供，此为自建版，待原厂原版到位后可对照替换）
# 美控分区表（dts part5）：littlefs 0x7e0000 长度 0x180000，文件名 littlefs.img
# NOR 4K sectors（CONFIG_MTD_SPI_NOR_USE_4K_SECTORS=y）→ page/block = 4096

. $BR2_CONFIG > /dev/null 2>&1
export BR2_CONFIG

MKLITTLEFS=${TOPDIR}/build/tools/mklittlefs
LFS_PAGE=4096
LFS_BLOCK=4096

if [ ! -d ${DATA_DIR} ] ; then
	echo "post-image-littlefs: DATA_DIR not exists, create empty one"
	mkdir -p ${DATA_DIR}
fi

echo "Generating littlefs.img ....."
${MKLITTLEFS} --page ${LFS_PAGE} --block ${LFS_BLOCK} ${DATA_DIR} ${IMAGES_DIR}/littlefs.img
echo "Generating littlefs.img done"
