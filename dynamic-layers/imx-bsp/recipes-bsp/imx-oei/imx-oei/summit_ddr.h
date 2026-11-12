/* SPDX-License-Identifier: BSD-3-Clause */
/*
 * Memory variants of the DDR, see summit_ddr.c and the *_variants.c of the DDR_CONFIG.
 */
#ifndef __SUMMIT_DDR_H
#define __SUMMIT_DDR_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

/* The table of dram_timing a patch is for */
enum ddr_table {
    DDR_TBL_DDRC,       /* ddrc_cfg */
    DDR_TBL_PHY,        /* ddrphy_cfg */
    DDR_TBL_PIE,        /* ddrphy_pie */
    DDR_TBL_FSP0_DDRC,  /* fsp_cfg[0].ddrc_cfg */
    DDR_TBL_FSP0_PHY,   /* fsp_msg[0].fsp_phy_cfg */
    DDR_TBL_FSP0_MSGH,  /* fsp_msg[0].fsp_phy_msgh_cfg */
    DDR_TBL_FSP0_PIE,   /* fsp_msg[0].fsp_phy_pie_cfg */
};

/*
 * Either register values to write (cfg, entries of the type of the table)
 * or registers to drop (erase). Registers are in the order of the table.
 */
struct ddr_patch {
    uint8_t table;
    uint8_t num;
    const void *cfg;
    const uint32_t *erase;
};

#define DDR_PATCH(tbl, arr) { .table = (tbl), .num = ARRAY_SIZE(arr), .cfg = (arr), .erase = NULL }
#define DDR_ERASE(tbl, arr) { .table = (tbl), .num = ARRAY_SIZE(arr), .cfg = NULL, .erase = (arr) }

/*
 * dram_timing is built for the first variant, the others change it by
 * the patches of their set.
 */
struct ddr_variant {
    uint8_t mr8;    /* expected MR8 (density) */
    uint8_t ranks;  /* number of ranks that must answer */
    const struct ddr_patch *set;
    uint8_t num;    /* number of patches in the set */
};

extern const struct ddr_variant ddr_variants[];
extern const uint32_t ddr_variant_num;

/* Variant being initialized, saved with the training data */
extern uint32_t Ddr_Variant_Cur;
/* Skip the QuickBoot flow, used to retrain after a variant mismatch */
extern bool Ddr_Force_Train;

int Ddr_Init(uint32_t img_id);

#endif
