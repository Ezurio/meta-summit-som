// SPDX-License-Identifier: BSD-3-Clause
/*
 * Memory variants of the Nitrogen i.MX95 SMARC, for the DDR_CONFIG
 * NITROGEN_IMX95_LPDDR5_6400MTS_ecc_timing.
 *
 * The timing file is the one of the first variant (8GB), the
 * other variants are patches to its tables. The OEI tries the variants in the
 * order of ddr_variants[], so the largest first, and takes the one whose MR8
 * density and number of ranks match the memory.
 *
 * The patches are the differences of the DDR tool output of the 4GB memory to
 * the one of the 8GB, the tables not listed are the same. The trained CSR
 * list has the same registers in another order, it is left as it is.
 */

#include <stddef.h>
#include "ddr.h"
#include "summit_ddr.h"

/* 4GB, one rank */
static const struct ddrc_cfg_param ddr_ddrc_cfg_4gb_patch[] = {
    {0x5e080110, 0x41110001},
    {0x5e080000, 0xdf},
    {0x5e080010, 0x1},
    {0x5e080024, 0x80005ff},
    {0x5e080084, 0x0},
    {0x5e080d68, 0x1},
    {0x5e080d6c, 0x5fffffff},
};

static const struct ddrc_cfg_param ddr_fsp0_ddrc_cfg_4gb_patch[] = {
    {0x5e080104, 0x66000c},
    {0x5e080160, 0x1},
};

static const struct ddrphy_cfg_param ddr_ddrphy_cfg_4gb_patch[] = {
    {0x300ae, 0x280},
    {0x300ad, 0x280},
    {0x300ac, 0x280},
    {0x310ae, 0x280},
    {0x310ad, 0x280},
    {0x310ac, 0x280},
    {0x100a3, 0x911},
    {0x110a3, 0x91d},
    {0x120a3, 0x911},
    {0x130a3, 0x91d},
};

static const struct ddrphy_cfg_param ddr_phy_pie_4gb_patch[] = {
    {0x4101c, 0xcf08},
    {0x9090d, 0x0},
    {0x2007e, 0x11},
};

static const uint32_t ddr_fsp0_phy_4gb_erase[] = {
    0x1005f, 0x10061, 0x10063, 0x10065,
    0x1105f, 0x11061, 0x11063, 0x11065,
    0x1205f, 0x12061, 0x12063, 0x12065,
    0x1305f, 0x13061, 0x13063, 0x13065,
};

static const uint32_t ddr_fsp0_msgh_4gb_erase[] = {
    0x58000,
};

static const struct ddrphy_cfg_param ddr_fsp0_msgh_4gb_patch[] = {
    {0x58012, 0x110},
    {0x58020, 0x1},
    {0x58043, 0x1e1e},
    {0x58044, 0x1e1e},
};

static const struct ddrphy_cfg_param ddr_fsp0_pie_4gb_patch[] = {
    {0x4101c, 0xcf08},
    {0x90802, 0x1},
    {0x20072, 0x1},
    {0x9080e, 0x1},
    {0x20073, 0x1},
    {0x9080f, 0x1},
};

/* The erased registers are not in the values, the table is shortened first */
static const struct ddr_patch ddr_set_4gb[] = {
    DDR_PATCH(DDR_TBL_DDRC, ddr_ddrc_cfg_4gb_patch),
    DDR_PATCH(DDR_TBL_FSP0_DDRC, ddr_fsp0_ddrc_cfg_4gb_patch),
    DDR_PATCH(DDR_TBL_PHY, ddr_ddrphy_cfg_4gb_patch),
    DDR_PATCH(DDR_TBL_PIE, ddr_phy_pie_4gb_patch),
    DDR_ERASE(DDR_TBL_FSP0_PHY, ddr_fsp0_phy_4gb_erase),
    DDR_ERASE(DDR_TBL_FSP0_MSGH, ddr_fsp0_msgh_4gb_erase),
    DDR_PATCH(DDR_TBL_FSP0_MSGH, ddr_fsp0_msgh_4gb_patch),
    DDR_PATCH(DDR_TBL_FSP0_PIE, ddr_fsp0_pie_4gb_patch),
};

/* Tried in this order, the first is the DDR_CONFIG */
const struct ddr_variant ddr_variants[] = {
    { 0x19, 2, NULL, 0 },                                   /* 8GB, two ranks */
    { 0x19, 1, ddr_set_4gb, sizeof(ddr_set_4gb) / sizeof(ddr_set_4gb[0]) },
};

const uint32_t ddr_variant_num = sizeof(ddr_variants) / sizeof(ddr_variants[0]);
