/*------------------------------------------------------------------------------ */
/* <copyright file="htc_recv.c" company="Atheros"> */
/*    Copyright (c) 2007-2008 Atheros Corporation.  All rights reserved. */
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
/* Author(s): ="Atheros" */
/*============================================================================== */
#include "htc_internal.h"

#define HTCIssueRecv(t, p) \
    DevRecvPacket(&(t)->Device,  \
                  (p),          \
                  (p)->ActualLength)

#define DO_RCV_COMPLETION(t,p,e)            \
{                                           \
    if ((p)->ActualLength > 0) {            \
        AR_DEBUG_PRINTF(ATH_DEBUG_RECV, (" completing packet 0x%X (%d bytes) on ep : %d \n", \
            (A_UINT32)(p), (p)->ActualLength, (p)->Endpoint));  \
        (e)->EpCallBacks.EpRecv((e)->EpCallBacks.pContext,      \
                                (p));                           \
    } else {                                                    \
        AR_DEBUG_PRINTF(ATH_DEBUG_RECV, (" recycling empty packet \n"));  \
        HTC_RECYCLE_RX_PKT((t), (p), (e));                      \
    }                                                           \
}

#ifdef HTC_EP_STAT_PROFILING
#define HTC_RX_STAT_PROFILE(t,ep,lookAhead)            \
{                                                      \
    LOCK_HTC_RX((t));                                  \
    INC_HTC_EP_STAT((ep), RxReceived, 1);              \
    if ((lookAhead) != 0) {                            \
        INC_HTC_EP_STAT((ep), RxLookAheads, 1);        \
    }                                                  \
    UNLOCK_HTC_RX((t));                                \
}
#else
#define HTC_RX_STAT_PROFILE(t,ep,lookAhead)
#endif

/* Correction 0130: check a trailer without acting on it.  Always: every record header and
 * every record lies inside the trailer (the conditions on which HTCProcessTrailer stops with
 * A_EPROTO).  Strict, for a frame that is otherwise thrown away: also only known records,
 * credit records of whole entries naming connected endpoints with no more credits than the
 * target has in all, and lookahead records of full size. */
static A_STATUS HTCCheckTrailer(HTC_TARGET *target, A_UINT8 *pBuffer, int Length, A_BOOL Strict)
{
    HTC_RECORD_HDR    *pRecord;
    HTC_CREDIT_REPORT *pRpt;
    int                i;

        /* bounded: every pass takes at least sizeof(HTC_RECORD_HDR) bytes off Length */
    while (Length > 0) {
        if (Length < (int)sizeof(HTC_RECORD_HDR)) {
            return A_EPROTO;
        }
        pRecord = (HTC_RECORD_HDR *)pBuffer;
        Length -= sizeof(HTC_RECORD_HDR);
        pBuffer += sizeof(HTC_RECORD_HDR);
        if (pRecord->Length > Length) {
            return A_EPROTO;
        }
        if (Strict) {
            switch (pRecord->RecordID) {
                case HTC_RECORD_CREDITS:
                    if ((pRecord->Length < sizeof(HTC_CREDIT_REPORT)) ||
                        ((pRecord->Length % sizeof(HTC_CREDIT_REPORT)) != 0)) {
                        return A_EPROTO;
                    }
                    pRpt = (HTC_CREDIT_REPORT *)pBuffer;
                    for (i = 0; i < (int)(pRecord->Length / sizeof(HTC_CREDIT_REPORT)); i++, pRpt++) {
                        if ((pRpt->EndpointID >= ENDPOINT_MAX) ||
                            (0 == target->EndPoint[pRpt->EndpointID].ServiceID) ||
                            (pRpt->Credits > target->TargetCredits)) {
                            return A_EPROTO;
                        }
                    }
                    break;
                case HTC_RECORD_LOOKAHEAD:
                    if (pRecord->Length < sizeof(HTC_LOOKAHEAD_REPORT)) {
                        return A_EPROTO;
                    }
                    break;
                default:
                    return A_EPROTO;
            }
        }
        pBuffer += pRecord->Length;
        Length -= pRecord->Length;
    }

    return A_OK;
}

static INLINE A_STATUS HTCProcessTrailer(HTC_TARGET *target,
                                         A_UINT8    *pBuffer,
                                         int         Length,
                                         A_UINT32   *pNextLookAhead,
                                         HTC_ENDPOINT_ID FromEndpoint)
{
    HTC_RECORD_HDR          *pRecord;
    A_UINT8                 *pRecordBuf;
    HTC_LOOKAHEAD_REPORT    *pLookAhead;
    A_UINT8                 *pOrigBuffer;
    int                     origLength;
    A_STATUS                status;

    AR_DEBUG_PRINTF(ATH_DEBUG_RECV, ("+HTCProcessTrailer (length:%d) \n", Length));

    if (AR_DEBUG_LVL_CHECK(ATH_DEBUG_RECV)) {
        AR_DEBUG_PRINTBUF(pBuffer,Length,"Recv Trailer");
    }

    pOrigBuffer = pBuffer;
    origLength = Length;
    status = A_OK;

    if (htc_trailer_check_first && A_FAILED(HTCCheckTrailer(target, pBuffer, Length, FALSE))) {
            /* correction 0142: malformed; refuse it before any record (credits) is applied */
        status = A_EPROTO;
        Length = 0;
    }

    while (Length > 0) {

        if (Length < sizeof(HTC_RECORD_HDR)) {
            status = A_EPROTO;
            break;
        }
            /* these are byte aligned structs */
        pRecord = (HTC_RECORD_HDR *)pBuffer;
        Length -= sizeof(HTC_RECORD_HDR);
        pBuffer += sizeof(HTC_RECORD_HDR);

        if (pRecord->Length > Length) {
                /* no room left in buffer for record */
            AR_DEBUG_PRINTF(ATH_DEBUG_ERR,
                (" invalid record length: %d (id:%d) buffer has: %d bytes left \n",
                        pRecord->Length, pRecord->RecordID, Length));
            status = A_EPROTO;
            break;
        }
            /* start of record follows the header */
        pRecordBuf = pBuffer;

        switch (pRecord->RecordID) {
            case HTC_RECORD_CREDITS:
                AR_DEBUG_ASSERT(pRecord->Length >= sizeof(HTC_CREDIT_REPORT));
                HTCProcessCreditRpt(target,
                                    (HTC_CREDIT_REPORT *)pRecordBuf,
                                    pRecord->Length / (sizeof(HTC_CREDIT_REPORT)),
                                    FromEndpoint);
                break;
            case HTC_RECORD_LOOKAHEAD:
                AR_DEBUG_ASSERT(pRecord->Length >= sizeof(HTC_LOOKAHEAD_REPORT));
                pLookAhead = (HTC_LOOKAHEAD_REPORT *)pRecordBuf;
                    /* correction 0142: a short record is ignored, not read past its end */
                if ((pRecord->Length >= sizeof(HTC_LOOKAHEAD_REPORT)) &&
                    (pLookAhead->PreValid == ((~pLookAhead->PostValid) & 0xFF)) &&
                    (pNextLookAhead != NULL)) {

                    AR_DEBUG_PRINTF(ATH_DEBUG_RECV,
                                (" LookAhead Report Found (pre valid:0x%X, post valid:0x%X) \n",
                                pLookAhead->PreValid,
                                pLookAhead->PostValid));

                        /* look ahead bytes are valid, copy them over */
                    ((A_UINT8 *)pNextLookAhead)[0] = pLookAhead->LookAhead[0];
                    ((A_UINT8 *)pNextLookAhead)[1] = pLookAhead->LookAhead[1];
                    ((A_UINT8 *)pNextLookAhead)[2] = pLookAhead->LookAhead[2];
                    ((A_UINT8 *)pNextLookAhead)[3] = pLookAhead->LookAhead[3];

                    if (AR_DEBUG_LVL_CHECK(ATH_DEBUG_RECV)) {
                        DebugDumpBytes((A_UINT8 *)pNextLookAhead,4,"Next Look Ahead");
                    }
                }
                break;
            default:
                AR_DEBUG_PRINTF(ATH_DEBUG_ERR, (" unhandled record: id:%d length:%d \n",
                        pRecord->RecordID, pRecord->Length));
                break;
        }

        if (A_FAILED(status)) {
            break;
        }

            /* advance buffer past this record for next time around */
        pBuffer += pRecord->Length;
        Length -= pRecord->Length;
    }

    if (A_FAILED(status)) {
        DebugDumpBytes(pOrigBuffer,origLength,"BAD Recv Trailer");
    }

    AR_DEBUG_PRINTF(ATH_DEBUG_RECV, ("-HTCProcessTrailer \n"));
    return status;

}

/* Correction 0130.  A frame whose header does not match the lookahead that sized its read is
 * dropped, but it was read: if it is a whole frame of a connected endpoint, its trailer carries
 * a credit report the chip will not send again (reports count the credits since the last one).
 * The credits are taken only when the frame, padded to a block, fills exactly the blocks that
 * were read (it began and ended where the read did: a message of the chip, not bytes from
 * inside one) and its trailer passes the strict check; the lookahead record is not used.
 * Called with no lock held, like HTCProcessRecvHeader. */
static void HTCRecoverCredits(HTC_TARGET *target, HTC_PACKET *pPacket, A_UINT8 *pBuf)
{
    A_UINT8   endpoint   = A_GET_UINT8_FIELD(pBuf, HTC_FRAME_HDR, EndpointID);
    A_UINT8   flags      = A_GET_UINT8_FIELD(pBuf, HTC_FRAME_HDR, Flags);
    A_UINT16  payloadLen = A_GET_UINT16_FIELD(pBuf, HTC_FRAME_HDR, PayloadLen);
    A_UINT8   trailerLen = A_GET_UINT8_FIELD(pBuf, HTC_FRAME_HDR, ControlBytes[0]);
    A_UINT32  blockMask  = target->Device.BlockMask;
    A_UINT32  readLength;
    A_UINT8  *pTrailer;

        /* what DevRecvPacket read: the expected length padded to a whole block */
    readLength = (pPacket->ActualLength + blockMask) & ~blockMask;

    if ((endpoint >= ENDPOINT_MAX) || (0 == target->EndPoint[endpoint].ServiceID) ||
        !(flags & HTC_FLAGS_RECV_TRAILER) ||
        (readLength > pPacket->BufferLength) ||
        ((((A_UINT32)payloadLen + HTC_HDR_LENGTH + blockMask) & ~blockMask) != readLength) ||
        (trailerLen < sizeof(HTC_RECORD_HDR)) || (trailerLen > payloadLen)) {
        return;
    }

    pTrailer = pBuf + HTC_HDR_LENGTH + payloadLen - trailerLen;

    if (A_FAILED(HTCCheckTrailer(target, pTrailer, trailerLen, TRUE))) {
        return;
    }
        /* no next lookahead is taken (NULL): only the credit records act */
    if (A_SUCCESS(HTCProcessTrailer(target, pTrailer, trailerLen, NULL, (HTC_ENDPOINT_ID)endpoint))) {
        htc_rx_credits_recovered++;
    }
}

/* process a received message (i.e. strip off header, process any trailer data)
 * note : locks must be released when this function is called */
static A_STATUS HTCProcessRecvHeader(HTC_TARGET *target, HTC_PACKET *pPacket, A_UINT32 *pNextLookAhead)
{
    A_UINT8   temp;
    A_UINT8   *pBuf;
    A_STATUS  status = A_OK;
    A_UINT16  payloadLen;
    A_UINT32  lookAhead;

    pBuf = pPacket->pBuffer;

    AR_DEBUG_PRINTF(ATH_DEBUG_RECV, ("+HTCProcessRecvHeader \n"));

    if (AR_DEBUG_LVL_CHECK(ATH_DEBUG_RECV)) {
        AR_DEBUG_PRINTBUF(pBuf,pPacket->ActualLength,"HTC Recv PKT");
    }

    do {
        /* note, we cannot assume the alignment of pBuffer, so we use the safe macros to
         * retrieve 16 bit fields */
        payloadLen = A_GET_UINT16_FIELD(pBuf, HTC_FRAME_HDR, PayloadLen);

        ((A_UINT8 *)&lookAhead)[0] = pBuf[0];
        ((A_UINT8 *)&lookAhead)[1] = pBuf[1];
        ((A_UINT8 *)&lookAhead)[2] = pBuf[2];
        ((A_UINT8 *)&lookAhead)[3] = pBuf[3];

        if (lookAhead != pPacket->HTCReserved) {
            /* somehow the lookahead that gave us the full read length did not
             * reflect the actual header in the pending message */
             AR_DEBUG_PRINTF(ATH_DEBUG_ERR,
                    ("HTCProcessRecvHeader, lookahead mismatch! \n"));
             DebugDumpBytes((A_UINT8 *)&pPacket->HTCReserved,4,"Expected Message LookAhead");
             DebugDumpBytes(pBuf,sizeof(HTC_FRAME_HDR),"Current Frame Header");
#ifdef HTC_CAPTURE_LAST_FRAME
            DebugDumpBytes((A_UINT8 *)&target->LastFrameHdr,sizeof(HTC_FRAME_HDR),"Last Frame Header");
            if (target->LastTrailerLength != 0) {
                DebugDumpBytes(target->LastTrailer,
                               target->LastTrailerLength,
                               "Last trailer");
            }
#endif
            if (htc_mismatch_credits) {
                    /* correction 0130: the frame is dropped, but its credit report is
                     * taken if the frame is whole and sound */
                HTCRecoverCredits(target, pPacket, pBuf);
            }
            status = A_EPROTO;
            break;
        }

            /* get flags */
        temp = A_GET_UINT8_FIELD(pBuf, HTC_FRAME_HDR, Flags);

        if (temp & HTC_FLAGS_RECV_TRAILER) {
            /* this packet has a trailer */

                /* extract the trailer length in control byte 0 */
            temp = A_GET_UINT8_FIELD(pBuf, HTC_FRAME_HDR, ControlBytes[0]);

            if ((temp < sizeof(HTC_RECORD_HDR)) || (temp > payloadLen)) {
                AR_DEBUG_PRINTF(ATH_DEBUG_ERR,
                    ("HTCProcessRecvHeader, invalid header (payloadlength should be :%d, CB[0] is:%d) \n",
                        payloadLen, temp));
                status = A_EPROTO;
                break;
            }

                /* process trailer data that follows HDR + application payload */
            status = HTCProcessTrailer(target,
                                       (pBuf + HTC_HDR_LENGTH + payloadLen - temp),
                                       temp,
                                       pNextLookAhead,
                                       pPacket->Endpoint);

            if (A_FAILED(status)) {
                break;
            }

#ifdef HTC_CAPTURE_LAST_FRAME
            A_MEMCPY(target->LastTrailer, (pBuf + HTC_HDR_LENGTH + payloadLen - temp), temp);
            target->LastTrailerLength = temp;
#endif
                /* trim length by trailer bytes */
            pPacket->ActualLength -= temp;
        }
#ifdef HTC_CAPTURE_LAST_FRAME
         else {
            target->LastTrailerLength = 0;
        }
#endif

            /* if we get to this point, the packet is good */
            /* remove header and adjust length */
        pPacket->pBuffer += HTC_HDR_LENGTH;
        pPacket->ActualLength -= HTC_HDR_LENGTH;

    } while (FALSE);

    if (A_FAILED(status)) {
            /* correction 0130: counted, the frame is dropped */
        htc_rx_lost_frames++;
            /* dump the whole packet */
        DebugDumpBytes(pBuf,pPacket->ActualLength,"BAD HTC Recv PKT");
    } else {
#ifdef HTC_CAPTURE_LAST_FRAME
        A_MEMCPY(&target->LastFrameHdr,pBuf,sizeof(HTC_FRAME_HDR));
#endif
        if (AR_DEBUG_LVL_CHECK(ATH_DEBUG_RECV)) {
            if (pPacket->ActualLength > 0) {
                AR_DEBUG_PRINTBUF(pPacket->pBuffer,pPacket->ActualLength,"HTC - Application Msg");
            }
        }
    }

    AR_DEBUG_PRINTF(ATH_DEBUG_RECV, ("-HTCProcessRecvHeader \n"));
    return status;
}

/* asynchronous completion handler for recv packet fetching, when the device layer
 * completes a read request, it will call this completion handler */
void HTCRecvCompleteHandler(void *Context, HTC_PACKET *pPacket)
{
    HTC_TARGET      *target = (HTC_TARGET *)Context;
    HTC_ENDPOINT    *pEndpoint;
    A_UINT32        nextLookAhead = 0;
    A_STATUS        status;

    AR_DEBUG_PRINTF(ATH_DEBUG_RECV, ("+HTCRecvCompleteHandler (status:%d, ep:%d) \n",
                pPacket->Status, pPacket->Endpoint));

    AR_DEBUG_ASSERT(pPacket->Endpoint < ENDPOINT_MAX);
    pEndpoint = &target->EndPoint[pPacket->Endpoint];
    pPacket->Completion = NULL;

        /* get completion status */
    status = pPacket->Status;

    do {
        if (A_FAILED(status)) {
            AR_DEBUG_PRINTF(ATH_DEBUG_ERR, ("HTCRecvCompleteHandler: request failed (status:%d, ep:%d) \n",
                pPacket->Status, pPacket->Endpoint));
                /* correction 0130: the read failed, the frame is lost */
            htc_rx_lost_frames++;
            break;
        }
            /* process the header for any trailer data */
        status = HTCProcessRecvHeader(target,pPacket,&nextLookAhead);

        if (A_FAILED(status)) {
            break;
        }
            /* was there a lookahead for the next packet? */
        if (nextLookAhead != 0) {
            A_STATUS nextStatus;
            AR_DEBUG_PRINTF(ATH_DEBUG_RECV,
                            ("HTCRecvCompleteHandler - next look ahead was non-zero : 0x%X \n",
                             nextLookAhead));
                /* we have another packet, get the next packet fetch started (pipelined) before
                 * we call into the endpoint's callback, this will start another async request */
            nextStatus = HTCRecvMessagePendingHandler(target,&nextLookAhead,NULL);
            if (A_EPROTO == nextStatus) {
                AR_DEBUG_PRINTF(ATH_DEBUG_ERR,
                            ("Next look ahead from recv header was INVALID\n"));
                DebugDumpBytes((A_UINT8 *)&nextLookAhead,
                                4,
                                "BAD lookahead from lookahead report");
            }
        } else {
             AR_DEBUG_PRINTF(ATH_DEBUG_RECV,
            ("HTCRecvCompleteHandler - rechecking for more messages...\n"));
            /* if we did not get anything on the look-ahead,
             * call device layer to asynchronously re-check for messages. If we can keep the async
             * processing going we get better performance.  If there is a pending message we will keep processing
             * messages asynchronously which should pipeline things nicely */
            DevCheckPendingRecvMsgsAsync(&target->Device);
        }

            /* correction 0131: a message went through */
        target->RxRejectCount = 0;
        HTC_RX_STAT_PROFILE(target,pEndpoint,nextLookAhead);
        DO_RCV_COMPLETION(target,pPacket,pEndpoint);

    } while (FALSE);

    if (A_FAILED(status)) {
         AR_DEBUG_PRINTF(ATH_DEBUG_ERR,
                         ("HTCRecvCompleteHandler , message fetch failed (status = %d) \n",
                         status));
            /* recyle this packet */
         HTC_RECYCLE_RX_PKT(target, pPacket, pEndpoint);
    }

    AR_DEBUG_PRINTF(ATH_DEBUG_RECV, ("-HTCRecvCompleteHandler\n"));
}

/* synchronously wait for a control message from the target,
 * This function is used at initialization time ONLY.  At init messages
 * on ENDPOINT 0 are expected. */
A_STATUS HTCWaitforControlMessage(HTC_TARGET *target, HTC_PACKET **ppControlPacket)
{
    A_STATUS        status;
    A_UINT32        lookAhead;
    HTC_PACKET      *pPacket = NULL;
    HTC_FRAME_HDR   *pHdr;

    AR_DEBUG_PRINTF(ATH_DEBUG_RECV,("+HTCWaitforControlMessage \n"));

    do  {

        *ppControlPacket = NULL;

            /* call the polling function to see if we have a message */
        status = DevPollMboxMsgRecv(&target->Device,
                                    &lookAhead,
                                    HTC_TARGET_RESPONSE_TIMEOUT);

        if (A_FAILED(status)) {
            break;
        }

        AR_DEBUG_PRINTF(ATH_DEBUG_RECV,
                ("HTCWaitforControlMessage : lookAhead : 0x%X \n", lookAhead));

            /* check the lookahead */
        pHdr = (HTC_FRAME_HDR *)&lookAhead;

        if (pHdr->EndpointID != ENDPOINT_0) {
                /* unexpected endpoint number, should be zero */
            AR_DEBUG_ASSERT(FALSE);
            status = A_EPROTO;
            break;
        }

        if (A_FAILED(status)) {
                /* bad message */
            AR_DEBUG_ASSERT(FALSE);
            status = A_EPROTO;
            break;
        }

        pPacket = HTC_ALLOC_CONTROL_RX(target);

        if (pPacket == NULL) {
            AR_DEBUG_ASSERT(FALSE);
            status = A_NO_MEMORY;
            break;
        }

        pPacket->HTCReserved = lookAhead;
        pPacket->ActualLength = pHdr->PayloadLen + HTC_HDR_LENGTH;

        if (pPacket->ActualLength > pPacket->BufferLength) {
            AR_DEBUG_ASSERT(FALSE);
            status = A_EPROTO;
            break;
        }

            /* we want synchronous operation */
        pPacket->Completion = NULL;

            /* get the message from the device, this will block */
        status = HTCIssueRecv(target, pPacket);

        if (A_FAILED(status)) {
            break;
        }

            /* process receive header */
        status = HTCProcessRecvHeader(target,pPacket,NULL);

        pPacket->Status = status;

        if (A_FAILED(status)) {
            AR_DEBUG_PRINTF(ATH_DEBUG_ERR,
                    ("HTCWaitforControlMessage, HTCProcessRecvHeader failed (status = %d) \n",
                     status));
            break;
        }

            /* give the caller this control message packet, they are responsible to free */
        *ppControlPacket = pPacket;

    } while (FALSE);

    if (A_FAILED(status)) {
        if (pPacket != NULL) {
                /* cleanup buffer on error */
            HTC_FREE_CONTROL_RX(target,pPacket);
        }
    }

    AR_DEBUG_PRINTF(ATH_DEBUG_RECV,("-HTCWaitforControlMessage \n"));

    return status;
}

/* Correction 0131.  Called when the lookahead the interrupt handler read from the chip's
 * register was refused before anything was read.  That message stays at the head of mailbox 0
 * and keeps the interrupt asserted, so every later pass reads the same lookahead and fails
 * again.  It is not read out: such a lookahead cannot come from a message the firmware sent,
 * so its length cannot be trusted, and a read beyond what the chip queued (RX underflow) is
 * fatal to the firmware.  The first refusals end the pass as before, so a misread register is
 * read again; when the same value is refused HTC_STUCK_LOOKAHEAD_PASSES passes in a row, the
 * mailbox interrupt is masked (the write the "no buffers" case uses), receive stays off until
 * HTCStart, and the failure is reported.  Runs in the interrupt handler's thread (synchronous
 * mode), no lock held. */
static A_STATUS HTCStuckLookAhead(HTC_TARGET *target, A_UINT32 LookAhead, A_BOOL AsyncProc)
{
    A_STATUS status;

    htc_rx_bad_lookaheads++;

    if ((target->RxRejectCount > 0) && (target->RxRejectedLookAhead == LookAhead)) {
        target->RxRejectCount++;
    } else {
        target->RxRejectCount = 1;
        target->RxRejectedLookAhead = LookAhead;
    }

    if (target->RxRejectCount < HTC_STUCK_LOOKAHEAD_PASSES) {
        if (printk_ratelimit()) {
            printk(KERN_WARNING "AR6000 HTC: receive lookahead 0x%08X refused\n", LookAhead);
        }
        return A_EPROTO;    /* as before: this pass ends, the next one reads the register again */
    }

    target->RxRejectCount = 0;

    status = DevStopRecv(&target->Device, AsyncProc ? DEV_STOP_RECV_ASYNC : DEV_STOP_RECV_SYNC);

    if (A_SUCCESS(status)) {
            /* only HTCStart turns receive on again */
        LOCK_HTC_RX(target);
        target->HTCStateFlags |= HTC_STATE_RECV_FAILED;
        UNLOCK_HTC_RX(target);
        htc_rx_stopped++;
    }

    if (printk_ratelimit()) {
        printk(KERN_ERR "AR6000 HTC: receive lookahead 0x%08X refused %d times in a row; "
               "receive stopped (status %d) until HTC is restarted\n",
               LookAhead, HTC_STUCK_LOOKAHEAD_PASSES, status);
    }

    if (target->Device.TargetFailureCallback != NULL) {
        /* 0253: a receive that is now off for good is reported as such (HTC_FAILURE_RX_STOPPED upward), apart from
         * the chip's own receive underflow; when the stop write failed receive still runs: reported as before */
        target->Device.TargetFailureCallback(target, A_SUCCESS(status) ? AR6K_TARGET_RX_STOPPED :
                                                                         AR6K_TARGET_RX_ERROR);
    }

    return A_SUCCESS(status) ? A_OK : A_EPROTO;
}

/* callback when device layer or lookahead report parsing detects a pending message */
A_STATUS HTCRecvMessagePendingHandler(void *Context, A_UINT32 *LookAhead, A_BOOL *pAsyncProc)
{
    HTC_TARGET      *target = (HTC_TARGET *)Context;
    A_STATUS         status = A_OK;
    HTC_PACKET      *pPacket = NULL;
    HTC_FRAME_HDR   *pHdr = NULL;
    HTC_ENDPOINT    *pEndpoint = NULL;
    A_BOOL          asyncProc = FALSE;
    A_BOOL          rejected = FALSE;   /* correction 0131: lookahead refused before any read */
    A_BOOL          firstPass = TRUE;   /* correction 0131: *LookAhead is still the caller's */
    HTC_ENDPOINT_ID waitEndpoint = ENDPOINT_MAX;   /* correction 0133: endpoint without buffers */
    A_BOOL          reenable = FALSE;

    AR_DEBUG_PRINTF(ATH_DEBUG_RECV,("+HTCRecvMessagePendingHandler LookAhead:0x%X \n", *LookAhead));
    
    if (IS_DEV_IRQ_PROCESSING_ASYNC_ALLOWED(&target->Device)) {
            /* We use async mode to get the packets if the device layer supports it.
             * The device layer interfaces with HIF in which HIF may have restrictions on
             * how interrupts are processed */
        asyncProc = TRUE;
    }

    if (pAsyncProc != NULL) {
            /* indicate to caller how we decided to process this */
        *pAsyncProc = asyncProc;
    }

    while (TRUE) {
        pHdr = (HTC_FRAME_HDR *)LookAhead;

        if (htc_zero_lookahead_stuck && firstPass && (pAsyncProc != NULL) && (0 == *LookAhead)) {
                /* correction 0140: a valid register lookahead of zero; the firmware never sends
                 * an all-zero header, so it is refused like an unknown endpoint, not fetched */
            status = A_EPROTO;
            rejected = TRUE;
            break;
        }

        if (pHdr->EndpointID >= ENDPOINT_MAX) {
            AR_DEBUG_PRINTF(ATH_DEBUG_ERR,("Invalid Endpoint in look-ahead: %d \n",pHdr->EndpointID));
                /* invalid endpoint */
            status = A_EPROTO;
            rejected = TRUE;
            break;
        }

        if (pHdr->PayloadLen > HTC_MAX_PAYLOAD_LENGTH) {
            AR_DEBUG_PRINTF(ATH_DEBUG_ERR,("Payload length %d exceeds max HTC : %d !\n",
                    pHdr->PayloadLen, HTC_MAX_PAYLOAD_LENGTH));
            status = A_EPROTO;
            rejected = TRUE;
            break;
        }

        pEndpoint = &target->EndPoint[pHdr->EndpointID];

        if (0 == pEndpoint->ServiceID) {
            AR_DEBUG_PRINTF(ATH_DEBUG_ERR,("Endpoint %d is not connected !\n",pHdr->EndpointID));
                /* endpoint isn't even connected */
            status = A_EPROTO;
            rejected = TRUE;
            break;
        }

        if (pEndpoint->EpCallBacks.EpRecvAlloc != NULL) {
                /* user is using a per-packet allocation callback */
            pPacket = pEndpoint->EpCallBacks.EpRecvAlloc(pEndpoint->EpCallBacks.pContext,
                                                         (HTC_ENDPOINT_ID) pHdr->EndpointID,
                                                         pHdr->PayloadLen + sizeof(HTC_FRAME_HDR));

                /* lock RX, in case this allocation fails, we need to update internal state below */

            LOCK_HTC_RX(target);

        } else {
                /* user is using a refill handler that can refill multiple HTC buffers */
                /* lock RX to get a buffer */
            LOCK_HTC_RX(target);

                /* get a packet from the endpoint recv queue */
            pPacket = HTC_PACKET_DEQUEUE(&pEndpoint->RxBuffers);

            if (NULL == pPacket) {
                    /* check for refill handler */
                if (pEndpoint->EpCallBacks.EpRecvRefill != NULL) {
                    UNLOCK_HTC_RX(target);
                        /* call the re-fill handler */
                    pEndpoint->EpCallBacks.EpRecvRefill(pEndpoint->EpCallBacks.pContext,
                                                        (HTC_ENDPOINT_ID) pHdr->EndpointID);
                    LOCK_HTC_RX(target);
                        /* check if we have more buffers */
                    pPacket = HTC_PACKET_DEQUEUE(&pEndpoint->RxBuffers);
                        /* fall through */
                }
            }
        }

        if (NULL == pPacket) {
                /* this is not an error, we simply need to mark that we are waiting for buffers.
                 * correction 0133: the mark is published below, once receive is stopped */
            waitEndpoint = (HTC_ENDPOINT_ID) pHdr->EndpointID;
            status = A_NO_MEMORY;
        }

        if (HTC_STOPPING(target)) {
            status = A_ECANCELED;
        }

        UNLOCK_HTC_RX(target);

        if (A_FAILED(status)) {
            /* no buffers or stopping */
            break;
        }

        pPacket->PktInfo.AsRx.IndicationFlags = 0;

        AR_DEBUG_ASSERT(pPacket->Endpoint == pHdr->EndpointID);

            /* make sure this message can fit in the endpoint buffer */
        if ((pHdr->PayloadLen + HTC_HDR_LENGTH) > pPacket->BufferLength) {
            AR_DEBUG_PRINTF(ATH_DEBUG_ERR,
                    ("Payload Length Error : header reports payload of: %d, endpoint buffer size: %d \n",
                    pHdr->PayloadLen, pPacket->BufferLength));
            status = A_EPROTO;
            rejected = TRUE;
            break;
        }

        pPacket->HTCReserved = *LookAhead; /* set expected look ahead */
            /* set the amount of data to fetch */
        pPacket->ActualLength = pHdr->PayloadLen + HTC_HDR_LENGTH;

        if (asyncProc) {
                /* we use async mode to get the packet if the device layer supports it
                 * set our callback and context */
            pPacket->Completion = HTCRecvCompleteHandler;
            pPacket->pContext = target;
        } else {
                /* fully synchronous */
            pPacket->Completion = NULL;
        }

            /* go fetch the packet */
        status = HTCIssueRecv(target, pPacket);

        if (A_FAILED(status)) {
            if ((A_EINVAL != status) && (A_PENDING != status)) {
                    /* correction 0130: the bus read failed, the frame is lost (A_EINVAL is
                     * DevRecvPacket's refusal before any read) */
                htc_rx_lost_frames++;
            }
            if ((A_EINVAL == status) && !asyncProc) {
                    /* correction 0131: nothing was read, the message is still in the mailbox */
                rejected = TRUE;
            }
            break;
        }

        if (asyncProc) {
                /* we did this asynchronously so we can get out of the loop, the asynch processing
                 * creates a chain of requests to continue processing pending messages in the
                 * context of callbacks  */
            break;
        }

            /* in the sync case, we process the packet, check lookaheads and then repeat */

        *LookAhead = 0;
        status = HTCProcessRecvHeader(target,pPacket,LookAhead);

        if (A_FAILED(status)) {
            break;
        }

            /* correction 0131: a message went through */
        target->RxRejectCount = 0;

        HTC_RX_STAT_PROFILE(target,pEndpoint,*LookAhead);

            /* check lookahead to see if we can indicate next packet hint to recv callback */
            /* correction 0143: the value, not the pointer */
        if (*LookAhead != 0) {
            pHdr = (HTC_FRAME_HDR *)LookAhead;
                /* check to see if the "next" packet is from the same endpoint of the
                   completing packet */
            if (pHdr->EndpointID == pPacket->Endpoint) {
                    /* check that there is a buffer available to actually fetch it
                     * NOTE: no need to lock RX here , since we are synchronously processing RX
                     * and we are only looking at the queue (not modifying it) */
                if (!HTC_QUEUE_EMPTY(&pEndpoint->RxBuffers)) {                        
                        /* provide a hint that there are more RX packets to fetch */
                    pPacket->PktInfo.AsRx.IndicationFlags |= HTC_RX_FLAGS_INDICATE_MORE_PKTS;        
                }             
            }                  
        }
        
        DO_RCV_COMPLETION(target,pPacket,pEndpoint);

        pPacket = NULL;
        firstPass = FALSE;   /* correction 0131: from here the lookahead comes from a trailer */

        if (0 == *LookAhead) {
            break;
        }

        /* check whether other OS contexts have queued any WMI command/data for WLAN. 
         * This check is needed only if WLAN Tx and Rx happens in same thread context */
        A_CHECK_DRV_TX();
    }

    if (A_NO_MEMORY == status) {
        AR_DEBUG_PRINTF(ATH_DEBUG_ERR,
                (" Endpoint :%d has no buffers, blocking receiver to prevent overrun.. \n",
                (pHdr != NULL) ? pHdr->EndpointID : 0xFFFF));
            /* try to stop receive at the device layer */
        DevStopRecv(&target->Device, asyncProc ? DEV_STOP_RECV_ASYNC : DEV_STOP_RECV_SYNC);
            /* correction 0133: publish the wait only now: a refill that saw the mark before
             * the stop landed would have unmasked first and been undone.  A buffer that came
             * in meanwhile found no mark, so unmask here instead. */
        LOCK_HTC_RX(target);
        if (waitEndpoint < ENDPOINT_MAX) {
            if (HTC_QUEUE_EMPTY(&target->EndPoint[waitEndpoint].RxBuffers)) {
                target->HTCStateFlags |= HTC_STATE_WAIT_BUFFERS;
                target->EpWaitingForBuffers = waitEndpoint;
            } else {
                reenable = TRUE;
            }
        }
        UNLOCK_HTC_RX(target);
        if (reenable && !HTC_STOPPING(target)) {
            DevEnableRecv(&target->Device, asyncProc ? DEV_ENABLE_RECV_ASYNC : DEV_ENABLE_RECV_SYNC);
        }
        status = A_OK;
    } else if (A_FAILED(status)) {
        AR_DEBUG_PRINTF(ATH_DEBUG_ERR,
                        ("Failed to get pending message : LookAhead Value: 0x%X (status = %d) \n",
                        *LookAhead, status));
        if (pPacket != NULL) {
                /* clean up packet on error */
            HTC_RECYCLE_RX_PKT(target, pPacket, pEndpoint);
        }
        if (HTC_STOPPING(target)) {
                /* HTC is stopping: block the receiver so no further message is fetched */
            AR_DEBUG_PRINTF(ATH_DEBUG_ERR,
                (" HTC stopping... blocking receiver to finish the stop \n"));
            DevStopRecv(&target->Device, asyncProc ? DEV_STOP_RECV_ASYNC : DEV_STOP_RECV_SYNC);
        }
    }

    if (rejected && firstPass && (pAsyncProc != NULL) && htc_stuck_lookahead_stop) {
            /* correction 0131: the caller is the interrupt handler (pAsyncProc set), so this
             * lookahead came from the chip's register; it was refused before anything was
             * read and the message stays at the head of mailbox 0 */
        status = HTCStuckLookAhead(target, *LookAhead, asyncProc);
        if (A_SUCCESS(status)) {
            *LookAhead = 0;     /* nothing more to fetch in this pass */
        }
    }

    AR_DEBUG_PRINTF(ATH_DEBUG_RECV,("-HTCRecvMessagePendingHandler \n"));

    return status;
}

/* Makes a buffer available to the HTC module */
A_STATUS HTCAddReceivePkt(HTC_HANDLE HTCHandle, HTC_PACKET *pPacket)
{
    HTC_TARGET *target = GET_HTC_TARGET_FROM_HANDLE(HTCHandle);
    HTC_ENDPOINT *pEndpoint;
    A_BOOL       unblockRecv = FALSE;
    A_STATUS     status = A_OK;
    HTC_ENDPOINT_ID waitEp = ENDPOINT_MAX;   /* correction 0133 */

    AR_DEBUG_PRINTF(ATH_DEBUG_SEND,
                    ("+- HTCAddReceivePkt: endPointId: %d, buffer: 0x%X, length: %d\n",
                    pPacket->Endpoint, (A_UINT32)pPacket->pBuffer, pPacket->BufferLength));

    do {
        AR_DEBUG_ASSERT(pPacket->Endpoint < ENDPOINT_MAX);

        pEndpoint = &target->EndPoint[pPacket->Endpoint];

        LOCK_HTC_RX(target);

        if (HTC_STOPPING(target)) {
            pPacket->Status = A_ECANCELED;
            status = A_ECANCELED;
            UNLOCK_HTC_RX(target);
            pEndpoint->EpCallBacks.EpRecv(pEndpoint->EpCallBacks.pContext, pPacket);
            break;
        }

            /* store receive packet */
        HTC_PACKET_ENQUEUE(&pEndpoint->RxBuffers, pPacket);

            /* check if we are blocked waiting for a new buffer */
        if (target->HTCStateFlags & HTC_STATE_WAIT_BUFFERS) {
            if (target->EpWaitingForBuffers == pPacket->Endpoint) {
                AR_DEBUG_PRINTF(ATH_DEBUG_RECV,(" receiver was blocked on ep:%d, unblocking.. \n",
                    target->EpWaitingForBuffers));
                target->HTCStateFlags &= ~HTC_STATE_WAIT_BUFFERS;
                waitEp = target->EpWaitingForBuffers;   /* correction 0133 */
                target->EpWaitingForBuffers = ENDPOINT_MAX;
                unblockRecv = TRUE;
            }
        }

        if (target->HTCStateFlags & HTC_STATE_RECV_FAILED) {
                /* correction 0131: receive was stopped on a stuck lookahead; only HTCStart
                 * turns it on again */
            unblockRecv = FALSE;
        }

        UNLOCK_HTC_RX(target);

        if (unblockRecv && !HTC_STOPPING(target)) {
                /* TODO : implement a buffer threshold count? */
            if (A_FAILED(DevEnableRecv(&target->Device,DEV_ENABLE_RECV_SYNC))) {
                    /* correction 0133: the write failed and receive is still masked: keep
                     * waiting, so the next buffer added tries again (once per buffer) */
                LOCK_HTC_RX(target);
                if (!(target->HTCStateFlags & HTC_STATE_WAIT_BUFFERS)) {
                    target->HTCStateFlags |= HTC_STATE_WAIT_BUFFERS;
                    target->EpWaitingForBuffers = waitEp;
                }
                UNLOCK_HTC_RX(target);
            }
        }

    } while (FALSE);

    return status;
}

void HTCUnblockRecv(HTC_HANDLE HTCHandle)
{
    HTC_TARGET *target = GET_HTC_TARGET_FROM_HANDLE(HTCHandle);
    A_BOOL      unblockRecv = FALSE;

    LOCK_HTC_RX(target);

        /* check if we are blocked waiting for a new buffer */
    if (target->HTCStateFlags & HTC_STATE_WAIT_BUFFERS) {
        AR_DEBUG_PRINTF(ATH_DEBUG_RECV,("HTCUnblockRx : receiver was blocked on ep:%d, unblocking.. \n",
            target->EpWaitingForBuffers));
        target->HTCStateFlags &= ~HTC_STATE_WAIT_BUFFERS;
        target->EpWaitingForBuffers = ENDPOINT_MAX;
        unblockRecv = TRUE;
    }

    if (target->HTCStateFlags & HTC_STATE_RECV_FAILED) {
            /* correction 0131: receive was stopped on a stuck lookahead */
        unblockRecv = FALSE;
    }

    UNLOCK_HTC_RX(target);

    if (unblockRecv && !HTC_STOPPING(target)) {
            /* re-enable */
        DevEnableRecv(&target->Device,DEV_ENABLE_RECV_ASYNC);
    }
}

static void HTCFlushEndpointRX(HTC_TARGET *target, HTC_ENDPOINT *pEndpoint)
{
    HTC_PACKET  *pPacket;

    LOCK_HTC_RX(target);

    while (1) {
        pPacket = HTC_PACKET_DEQUEUE(&pEndpoint->RxBuffers);
        if (NULL == pPacket) {
            break;
        }
        UNLOCK_HTC_RX(target);
        pPacket->Status = A_ECANCELED;
        pPacket->ActualLength = 0;
        AR_DEBUG_PRINTF(ATH_DEBUG_RECV, ("  Flushing RX packet:0x%X, length:%d, ep:%d \n",
                (A_UINT32)pPacket, pPacket->BufferLength, pPacket->Endpoint));
            /* give the packet back */
        pEndpoint->EpCallBacks.EpRecv(pEndpoint->EpCallBacks.pContext,
                                      pPacket);
        LOCK_HTC_RX(target);
    }

    UNLOCK_HTC_RX(target);


}

void HTCFlushRecvBuffers(HTC_TARGET *target)
{
    HTC_ENDPOINT    *pEndpoint;
    int             i;

    for (i = ENDPOINT_0; i < ENDPOINT_MAX; i++) {
        pEndpoint = &target->EndPoint[i];
        if (pEndpoint->ServiceID == 0) {
                /* not in use.. */
            continue;
        }
        HTCFlushEndpointRX(target,pEndpoint);
    }
}


void HTCEnableRecv(HTC_HANDLE HTCHandle)
{
    HTC_TARGET *target = GET_HTC_TARGET_FROM_HANDLE(HTCHandle);

    if (!HTC_STOPPING(target)) {
            /* re-enable */
        DevEnableRecv(&target->Device,DEV_ENABLE_RECV_SYNC);
    }
}

void HTCDisableRecv(HTC_HANDLE HTCHandle)
{
    HTC_TARGET *target = GET_HTC_TARGET_FROM_HANDLE(HTCHandle);

    if (!HTC_STOPPING(target)) {
            /* disable */
        DevStopRecv(&target->Device,DEV_STOP_RECV_SYNC);    /* correction 0149: the stop constant */
    }
}
