/*------------------------------------------------------------------------------ */
/* <copyright file="wlan_node.c" company="Atheros"> */
/*    Copyright (c) 2004-2008 Atheros Corporation.  All rights reserved. */
/*  */
/* This program is free software; you can redistribute it and/or modify */
/* it under the terms of the GNU General Public License version 2 as */
/* published by the Free Software Foundation; */
/* */
/* Software distributed under the License is distributed on an "AS */
/* IS" basis, WITHOUT WARRANTY OF ANY KIND, either express or */
/* implied. See the License for the specific language governing */
/* rights and limitations under the License. */
/* */
/* */
/*------------------------------------------------------------------------------ */
/*============================================================================== */
/* IEEE 802.11 node handling support. */
/* */
/* Author(s): ="Atheros" */
/*============================================================================== */
#include <a_config.h>
#include <athdefs.h>
#include <a_types.h>
#include <a_osapi.h>
#include <a_debug.h>
#include "htc.h"
#include "htc_api.h"
#include <wmi.h>
#include <ieee80211.h>
#include <wlan_api.h>
#include <wmi_api.h>
#include <ieee80211_node.h>

static void wlan_node_timeout(A_ATH_TIMER arg);

static bss_t * _ieee80211_find_node (struct ieee80211_node_table *nt,
                                     const A_UINT8 *macaddr);
void wlan_node_remove_core (struct ieee80211_node_table *nt, bss_t *ni);

/* 0257: 1 = scan-table nodes and their frame copies are allocated with A_MALLOC (GFP_KERNEL: the allocation may sleep in
 * reclaim; 0165); 0 = A_MALLOC_NOWAIT (GFP_ATOMIC, as stock): a failure costs one cached beacon, never a stall of the
 * real-time SDIO interrupt thread these allocations run in. Module parameter node_alloc_sleep (ar6000_drv.c). */
int node_alloc_sleep = 0;

bss_t *
wlan_node_alloc(struct ieee80211_node_table *nt, int wh_size)
{
    bss_t *ni;

    /* the only callers run in the SDIO interrupt thread with no lock held: they may sleep (0165), but need not
     * (0257, node_alloc_sleep) */
    ni = node_alloc_sleep ? A_MALLOC(sizeof(bss_t)) : A_MALLOC_NOWAIT(sizeof(bss_t));

    if (ni != NULL) {
        /* every field starts at 0 / NULL: ni_cie, ni_rssi, and ni_buf when wh_size is 0 */
        A_MEMZERO(ni, sizeof(bss_t));
        if (wh_size)
        {
        ni->ni_buf = node_alloc_sleep ? A_MALLOC(wh_size) : A_MALLOC_NOWAIT(wh_size);
        if (ni->ni_buf == NULL) {
            A_FREE(ni);
            ni = NULL;
            return ni;
        }
        }
    } else {
        return ni;
    }

    /* Make sure our lists are clean */
    ni->ni_list_next = NULL;
    ni->ni_list_prev = NULL;
    ni->ni_hash_next = NULL;
    ni->ni_hash_prev = NULL;
    /* not linked and not referenced until wlan_setup_node */
    ni->ni_table = NULL;
    ni->ni_refcnt = 0;

    /* */
    /* ni_scangen never initialized before and during suspend/resume of winmobile, */
    /* that some junk has been stored in this, due to this scan list didn't properly updated */
    /* */
    ni->ni_scangen   = 0;

#ifdef OS_ROAM_MANAGEMENT
    ni->ni_si_gen    = 0;
#endif

    return ni;
}

void
wlan_node_free(bss_t *ni)
{
    if (ni->ni_buf != NULL) {
        A_FREE(ni->ni_buf);
    }
    A_FREE(ni);
}

void
wlan_setup_node(struct ieee80211_node_table *nt, bss_t *ni,
                const A_UINT8 *macaddr)
{
    int hash;
    A_UINT32 timeoutValue = 0;

    A_MEMCPY(ni->ni_macaddr, macaddr, IEEE80211_ADDR_LEN);
    hash = IEEE80211_NODE_HASH (macaddr);
    ieee80211_node_initref (ni);     /* mark referenced */

    timeoutValue = nt->nt_nodeAge;

    ni->ni_tstamp = A_GET_MS (timeoutValue);

    IEEE80211_NODE_LOCK_BH(nt);

    /* linked: the reference set above is the table's, dropped when it is unlinked */
    ni->ni_table = nt;

    /* Insert at the end of the node list */
    ni->ni_list_next = NULL;
    ni->ni_list_prev = nt->nt_node_last;
    if(nt->nt_node_last != NULL)
    {
        nt->nt_node_last->ni_list_next = ni;
    }
    nt->nt_node_last = ni;
    if(nt->nt_node_first == NULL)
    {
        nt->nt_node_first = ni;
    }

    /* Insert into the hash list i.e. the bucket */
    if((ni->ni_hash_next = nt->nt_hash[hash]) != NULL)
    {
        nt->nt_hash[hash]->ni_hash_prev = ni;
    }
    ni->ni_hash_prev = NULL;
    nt->nt_hash[hash] = ni;

    if (!nt->isTimerArmed) {
        A_TIMEOUT_MS(&nt->nt_inact_timer, timeoutValue, 0);
        nt->isTimerArmed = TRUE;
    }

    IEEE80211_NODE_UNLOCK_BH(nt);
}

static bss_t *
_ieee80211_find_node(struct ieee80211_node_table *nt,
    const A_UINT8 *macaddr)
{
    bss_t *ni;
    int hash;

    IEEE80211_NODE_LOCK_ASSERT(nt);

    hash = IEEE80211_NODE_HASH(macaddr);
    for(ni = nt->nt_hash[hash]; ni; ni = ni->ni_hash_next) {
        if (IEEE80211_ADDR_EQ(ni->ni_macaddr, macaddr)) {
            ieee80211_node_incref(ni);  /* mark referenced */
            return ni;
        }
    }
    return NULL;
}

bss_t *
wlan_find_node(struct ieee80211_node_table *nt, const A_UINT8 *macaddr)
{
    bss_t *ni;

    IEEE80211_NODE_LOCK(nt);
    ni = _ieee80211_find_node(nt, macaddr);
    IEEE80211_NODE_UNLOCK(nt);
    return ni;
}

/* drop one reference; the last one frees the node.  Called with the node lock held. */
static void
wlan_node_dec_free(bss_t *ni)
{
    if (ieee80211_node_dectestref(ni)) {
        wlan_node_free(ni);
    }
}

/*
 * Called with the node lock held.  Takes ni out of the table and drops the table's
 * reference, if ni is still linked; a node another thread already took out is left
 * to the holders of its remaining references.
 */
static void
wlan_node_unlink_put(struct ieee80211_node_table *nt, bss_t *ni)
{
    if (ni->ni_table != nt) {
        return;
    }
    wlan_node_remove_core(nt, ni);
    ni->ni_table = NULL;
    wlan_node_dec_free(ni);
}

/*
 * Reclaim a node: remove it from the node table and drop the table's reference.
 * The memory is freed with the last reference: a thread that found the node
 * (wlan_find_node, wlan_find_Ssidnode) keeps it until its wlan_node_return.
 */
void
wlan_node_reclaim(struct ieee80211_node_table *nt, bss_t *ni)
{
    IEEE80211_NODE_LOCK(nt);
    wlan_node_unlink_put(nt, ni);
    IEEE80211_NODE_UNLOCK(nt);
}

void
wlan_free_allnodes(struct ieee80211_node_table *nt)
{
    bss_t *ni;

    /* under the lock: the ageing timer and the receive thread also unlink nodes.
     * Each pass unlinks the first node, so the loop ends. */
    IEEE80211_NODE_LOCK(nt);
    while ((ni = nt->nt_node_first) != NULL) {
        wlan_node_remove_core(nt, ni);
        ni->ni_table = NULL;
        wlan_node_dec_free(ni);
    }
    IEEE80211_NODE_UNLOCK(nt);
}

void
wlan_iterate_nodes(struct ieee80211_node_table *nt, wlan_node_iter_func *f,
                   void *arg)
{
    bss_t *ni;
    A_UINT32 gen;
    A_UINT32 numNodes = 0;

    IEEE80211_NODE_LOCK (nt);
    gen = ++nt->nt_scangen;     /* under the lock, like the rest of the table */
    for (ni = nt->nt_node_first; ni; ni = ni->ni_list_next) {
        /*if (ni->ni_scangen != gen) { */
        {
            numNodes++;
            ni->ni_scangen = gen;
            (void) ieee80211_node_incref(ni);
            (*f)(arg, ni);
            wlan_node_dec_free(ni);
        }
    }
    IEEE80211_NODE_UNLOCK (nt);

    /*RETAILMSG (1, (L"numNodes available ==> %d\n",  numNodes)); */
}

/*
 * Node table support.
 */
void
wlan_node_table_init(void *wmip, struct ieee80211_node_table *nt)
{
    int i;

    AR_DEBUG_PRINTF(ATH_DEBUG_WLAN, ("node table = 0x%x\n", (A_UINT32)nt));
    IEEE80211_NODE_LOCK_INIT(nt);

    nt->nt_node_first = nt->nt_node_last = NULL;
    for(i = 0; i < IEEE80211_NODE_HASHSIZE; i++)
    {
        nt->nt_hash[i] = NULL;
    }

    A_INIT_TIMER(&nt->nt_inact_timer, wlan_node_timeout, nt);
    nt->isTimerArmed = FALSE;
    nt->nt_wmip = wmip;
    nt->nt_nodeAge = WLAN_NODE_INACT_TIMEOUT_MSEC;

    /* */
    /* nt_scangen never initialized before and during suspend/resume of winmobile, */
    /* that some junk has been stored in this, due to this scan list didn't properly updated */
    /* */
    nt->nt_scangen   = 0;

#ifdef OS_ROAM_MANAGEMENT
    nt->nt_si_gen    = 0;
#endif
}

void
wlan_set_nodeage(struct ieee80211_node_table *nt, A_UINT32 nodeAge)
{
    nt->nt_nodeAge = nodeAge;
    return;
}
static void
wlan_node_timeout (A_ATH_TIMER arg)
{
    struct ieee80211_node_table *nt = (struct ieee80211_node_table *)arg;
    bss_t *bss, *nextBss;
    A_UINT8 myBssid[IEEE80211_ADDR_LEN], reArmTimer = FALSE;
    A_UINT32 timeoutValue = 0;

    timeoutValue = nt->nt_nodeAge;

    wmi_get_current_bssid(nt->nt_wmip, myBssid);

    /* The walk, every unlink and the re-arm happen under the node lock, which the
     * SDIO interrupt thread holds while it finds, inserts and reclaims nodes.  This
     * function runs from the timer softirq: on this PREEMPT_RT kernel that is a
     * thread and the lock is a sleeping rt lock, so it may block here; without
     * PREEMPT_RT spin_lock_bh is legal in softirq context.  A node another thread
     * still holds a reference to is only unlinked; its last holder frees it.  No
     * other thread can change the list while the lock is held, so nextBss stays
     * valid. */
    IEEE80211_NODE_LOCK(nt);
    bss = nt->nt_node_first;
    while (bss != NULL)
    {
        nextBss = bss->ni_list_next;
        if (A_MEMCMP(myBssid, bss->ni_macaddr, sizeof(myBssid)) != 0)
        {

            /* expired: compared by signed difference, so it holds across the
             * jiffies wrap (time_after_eq) */
            if ((A_INT32)(A_GET_MS(0) - bss->ni_tstamp) >= 0)
            {
               /*
                * free up all but the current bss - if set
                */
                wlan_node_unlink_put(nt, bss);
            }
            else
            {
                /*
                 * Re-arm timer, only when we have a bss other than
                 * current bss AND it is not aged-out.
                 */
                reArmTimer = TRUE;
            }
        }
        bss = nextBss;
    }

    if (reArmTimer)
        A_TIMEOUT_MS (&nt->nt_inact_timer, timeoutValue, 0);

    nt->isTimerArmed = reArmTimer;
    IEEE80211_NODE_UNLOCK(nt);
}

void
wlan_node_table_cleanup(struct ieee80211_node_table *nt)
{
    /* Wait for a running wlan_node_timeout before the table, which holds the timer,
     * is freed by wmi_shutdown; del_timer does not wait.  The caller is in process
     * context and holds no lock the timer function takes. */
#ifdef __linux__
    del_timer_sync(&nt->nt_inact_timer);
#else
    A_UNTIMEOUT(&nt->nt_inact_timer);
#endif
    A_DELETE_TIMER(&nt->nt_inact_timer);
    wlan_free_allnodes(nt);
    IEEE80211_NODE_LOCK_DESTROY(nt);
}

bss_t *
wlan_find_Ssidnode (struct ieee80211_node_table *nt, A_UCHAR *pSsid,
                    A_UINT32 ssidLength, A_BOOL bIsWPA2, A_BOOL bMatchSSID)
{
    bss_t   *ni = NULL;
    A_UCHAR *pIESsid = NULL;

    IEEE80211_NODE_LOCK (nt);

    for (ni = nt->nt_node_first; ni; ni = ni->ni_list_next) {
        pIESsid = ni->ni_cie.ie_ssid;
        /* a node without an SSID element, or with one shorter than ssidLength,
         * cannot match, and memcmp would read past the element */
        if ((pIESsid != NULL) && (pIESsid[1] <= 32) && (pIESsid[1] >= ssidLength)) {

            /* Step 1 : Check SSID */
            if (0x00 == memcmp (pSsid, &pIESsid[2], ssidLength)) {

                /* */
                /* Step 2.1 : Check MatchSSID is TRUE, if so, return Matched SSID */
                /* Profile, otherwise check whether WPA2 or WPA */
                /* */
                if (TRUE == bMatchSSID) {
                    ieee80211_node_incref (ni);  /* mark referenced */
                    IEEE80211_NODE_UNLOCK (nt);
                    return ni;
                }

                /* Step 2 : if SSID matches, check WPA or WPA2 */
                if (TRUE == bIsWPA2 && NULL != ni->ni_cie.ie_rsn) {
                    ieee80211_node_incref (ni);  /* mark referenced */
                    IEEE80211_NODE_UNLOCK (nt);
                    return ni;
                }
                if (FALSE == bIsWPA2 && NULL != ni->ni_cie.ie_wpa) {
                    ieee80211_node_incref(ni);  /* mark referenced */
                    IEEE80211_NODE_UNLOCK (nt);
                    return ni;
                }
            }
        }
    }

    IEEE80211_NODE_UNLOCK (nt);

    return NULL;
}

bss_t *
wlan_find_matching_Ssidnode (struct ieee80211_node_table *nt, A_UCHAR *pSsid,
                    A_UINT32 ssidLength, A_UINT32 dot11AuthMode, A_UINT32 authMode,
                   A_UINT32 pairwiseCryptoType, A_UINT32 grpwiseCryptoTyp)
{
    bss_t   *ni = NULL;
    bss_t   *best_ni = NULL;
    A_UCHAR *pIESsid = NULL;

    IEEE80211_NODE_LOCK (nt);

    for (ni = nt->nt_node_first; ni; ni = ni->ni_list_next) {
        pIESsid = ni->ni_cie.ie_ssid;
        /* as in wlan_find_Ssidnode */
        if ((pIESsid != NULL) && (pIESsid[1] <= 32) && (pIESsid[1] >= ssidLength)) {

            /* Step 1 : Check SSID */
            if (0x00 == memcmp (pSsid, &pIESsid[2], ssidLength)) {

                if (ni->ni_cie.ie_capInfo & 0x10)
                {

                    if ((NULL != ni->ni_cie.ie_rsn) && (WPA2_PSK_AUTH == authMode))
                    {
                        /* WPA2 */
                        if (NULL == best_ni)
                        {
                            best_ni = ni;
                        }
                        else if (ni->ni_rssi > best_ni->ni_rssi)
                        {
                            best_ni = ni;
                        }
                    }
                    else if ((NULL != ni->ni_cie.ie_wpa) && (WPA_PSK_AUTH == authMode))
                    {
                        /* WPA */
                        if (NULL == best_ni)
                        {
                            best_ni = ni;
                        }
                        else if (ni->ni_rssi > best_ni->ni_rssi)
                        {
                            best_ni = ni;
                        }
                    }
                    else if (WEP_CRYPT == pairwiseCryptoType)
                    {
                        /* WEP */
                        if (NULL == best_ni)
                        {
                            best_ni = ni;
                        }
                        else if (ni->ni_rssi > best_ni->ni_rssi)
                        {
                            best_ni = ni;
                        }
                    }
                }
                else
                {
                    /* open AP */
                    if ((OPEN_AUTH == authMode) && (NONE_CRYPT == pairwiseCryptoType))
                    {
                        if (NULL == best_ni)
                        {
                            best_ni = ni;
                        }
                        else if (ni->ni_rssi > best_ni->ni_rssi)
                        {
                            best_ni = ni;
                        }
                    }
                }
            }
        }
    }

    /* the caller gets a reference, as from wlan_find_Ssidnode (wlan_node_return) */
    if (best_ni != NULL) {
        ieee80211_node_incref(best_ni);
    }
    IEEE80211_NODE_UNLOCK (nt);

    return best_ni;
}


void
wlan_node_return (struct ieee80211_node_table *nt, bss_t *ni)
{
    IEEE80211_NODE_LOCK (nt);
    wlan_node_dec_free (ni);
    IEEE80211_NODE_UNLOCK (nt);
}

void
wlan_node_remove_core (struct ieee80211_node_table *nt, bss_t *ni)
{
    if(ni->ni_list_prev == NULL)
    {
        /* First in list so fix the list head */
        nt->nt_node_first = ni->ni_list_next;
    }
    else
    {
        ni->ni_list_prev->ni_list_next = ni->ni_list_next;
    }

    if(ni->ni_list_next == NULL)
    {
        /* Last in list so fix list tail */
        nt->nt_node_last = ni->ni_list_prev;
    }
    else
    {
        ni->ni_list_next->ni_list_prev = ni->ni_list_prev;
    }

    if(ni->ni_hash_prev == NULL)
    {
        /* First in list so fix the list head */
        int hash;
        hash = IEEE80211_NODE_HASH(ni->ni_macaddr);
        nt->nt_hash[hash] = ni->ni_hash_next;
    }
    else
    {
        ni->ni_hash_prev->ni_hash_next = ni->ni_hash_next;
    }

    if(ni->ni_hash_next != NULL)
    {
        ni->ni_hash_next->ni_hash_prev = ni->ni_hash_prev;
    }
}

bss_t *
wlan_node_remove(struct ieee80211_node_table *nt, A_UINT8 *bssid)
{
    bss_t *bss, *nextBss;

    IEEE80211_NODE_LOCK(nt);

    bss = nt->nt_node_first;

    while (bss != NULL)
    {
        nextBss = bss->ni_list_next;

        if (A_MEMCMP(bssid, bss->ni_macaddr, 6) == 0)
        {
            wlan_node_remove_core (nt, bss);
            bss->ni_table = NULL;   /* the table's reference passes to the caller */
            IEEE80211_NODE_UNLOCK(nt);
            return bss;
        }

        bss = nextBss;
    }

    IEEE80211_NODE_UNLOCK(nt);
    return NULL;
}
