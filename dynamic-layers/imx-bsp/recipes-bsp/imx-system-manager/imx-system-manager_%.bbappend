FILESEXTRAPATHS:prepend := "${THISDIR}/${PN}:"

SRC_URI:append:mx95-generic-bsp:summitsom = "\
     file://0001-boards-mcimx95evk-remove-pcal6408-references.patch \
     file://0002-boards-mcimx95evk-remove-pca2131-rtc.patch \
     file://0003-mx95evk-move-can1-to-a55-core.patch \
     "

SRC_URI:append:mx952-generic-bsp:summitsom = "\
     file://0001-boards-mcimx952evk-remove-pcal6408-references.patch \
     file://0002-boards-mcimx952evk-remove-pca2131-rtc.patch \
     file://0003-mx952evk-move-can1-to-a55-core.patch \
     "

SRC_URI:append:mx937-generic-bsp:summitsom = "\
     file://0001-boards-mcimx937frdm-remove-pcal6408-references.patch \
     file://0002-boards-mcimx937frdm-remove-pca2131-rtc.patch \
     file://0003-mx937frdm-move-can1-to-a55-core.patch \
     "
