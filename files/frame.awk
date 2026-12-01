# Builds quasar IPC frames that control Alice's voice.
# stdin: decimal byte values of the UTF-8 text (od -An -tu1 -v file)
# stdout: octal escape string for printf '%b'
# mode=cancel  -> cancel the current dialog (stops her answer / drops the in-flight request)
# mode=say     -> subscribe AliceCapability + START_VOCALIZE with the text
# Frames follow contrib/alice-say.py of yandex-station-extended (CC BY 4.0).

function vlen(v,  c) { c = 1; while (v >= 128) { v = int(v / 128); c++ } return c }
function ev(v)    { while (v >= 128) { printf "\\%03o", (v % 128) + 128; v = int(v / 128) } printf "\\%03o", v }
function len4(v)  { printf "\\%03o\\%03o\\%03o\\%03o", v % 256, int(v / 256) % 256, int(v / 65536) % 256, int(v / 16777216) % 256 }
function hdr2(f, l) { ev(f * 8 + 2); ev(l) }
function hdr(f)     { ev(f * 8) }
function ep_cap()   { hdr2(7, 15); printf "AliceCapability" }
function ep_close() { hdr(253); ev(210) }

function remote_len(rpc_len) {
    return (vlen(7 * 8 + 2) + vlen(15) + 15) + (vlen(8 * 8 + 2) + vlen(rpc_len) + rpc_len)
}

function frame_start(rpc_len,   rem) {
    rem = remote_len(rpc_len)
    len4(vlen(252 * 8 + 2) + vlen(rem) + rem + vlen(253 * 8) + vlen(210))
    hdr2(252, rem)
    ep_cap()
    hdr2(8, rpc_len)
}

function sub_start(payload_len,   rem) {
    rem = (vlen(7 * 8 + 2) + vlen(15) + 15) + (vlen(20 * 8 + 2) + vlen(payload_len) + payload_len)
    len4(vlen(252 * 8 + 2) + vlen(rem) + rem + vlen(253 * 8) + vlen(210))
    hdr2(252, rem)
    ep_cap()
    hdr2(20, payload_len)
}

{ for (i = 1; i <= NF; i++) { n++; b[n] = $i + 0 } }

END {
    if (mode == "cancel") {
        # CANCEL_DIALOG_AND_CLEAR_QUEUE = 6
        rpc1 = vlen(1 * 8) + vlen(6)
        frame_start(rpc1)
        hdr(1); ev(6)
        ep_close()
        exit
    }

    # ---- subscribe: payload = byte_field(1, "AliceCapability")
    rpc2 = vlen(1 * 8 + 2) + vlen(15) + 15
    sub_start(rpc2)
    hdr2(1, 15); printf "AliceCapability"
    ep_close()

    # ---- vocalize: rpc = integer(1,18) + integer(3,1) + byte_field(13, directive)
    ldir = vlen(1 * 8 + 2) + vlen(n) + n + vlen(2 * 8) + vlen(1)
    rpc3 = (vlen(1 * 8) + vlen(18)) + (vlen(3 * 8) + vlen(1)) + (vlen(13 * 8 + 2) + vlen(ldir) + ldir)
    frame_start(rpc3)
    hdr(1); ev(18)
    hdr(3); ev(1)
    hdr2(13, ldir)
    hdr2(1, n)
    for (i = 1; i <= n; i++) printf "\\%03o", b[i]
    hdr(2); ev(1)
    ep_close()
}
