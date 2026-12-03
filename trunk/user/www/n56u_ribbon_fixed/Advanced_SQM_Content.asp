<!DOCTYPE html>
<html>
<head>
<title>RM-AC2100 Wireless Router - SQM / QoS</title>
<meta http-equiv="Content-Type" content="text/html; charset=utf-8">
<meta http-equiv="Pragma" content="no-cache">
<meta http-equiv="Expires" content="0">

<link rel="shortcut icon" href="images/favicon.ico">
<link rel="icon" href="images/favicon.png">
<link rel="stylesheet" href="/bootstrap/css/bootstrap.min.css">
<link rel="stylesheet" href="/bootstrap/css/main.css">

<style>
.sqm-ui { padding: 16px; }
.sqm-ui .alert { margin: 0 0 14px; }
.sqm-card { background: #fff; border: 1px solid #ddd; border-radius: 4px; margin-bottom: 14px; }
.sqm-card-head { display: flex; align-items: center; justify-content: space-between; min-height: 28px; padding: 6px 14px; border-bottom: 1px solid #e5e5e5; background: #fafafa; border-radius: 4px 4px 0 0; }
.sqm-card-head h3 { margin: 0; font-size: 13px; line-height: 20px; }
.sqm-row { display: flex; align-items: center; justify-content: space-between; padding: 10px 14px; border-top: 1px solid #eee; }
.sqm-card-head + .sqm-row, .sqm-card > .sqm-row:first-child { border-top: 0; }
.sqm-label { flex: 1; min-width: 0; padding-right: 20px; }
.sqm-label label, .sqm-label strong { display: block; margin: 0; font-weight: bold; }
.sqm-hint { display: block; color: #777; font-size: 12px; line-height: 17px; }
.sqm-control { width: 220px; flex: none; }
.sqm-control select, .sqm-control input[type="text"], .sqm-control .input-append { margin: 0; }
.sqm-control select { width: 220px; }
.sqm-control .input-append { display: flex; }
.sqm-control .input-append input[type="text"] { flex: 1; min-width: 0; width: auto; }
.sqm-control .add-on { flex: none; min-width: 44px; text-align: center; }
.sqm-actions { display: flex; align-items: center; padding-top: 2px; }
.sqm-actions .btn { margin-right: 8px; }
.sqm-actions .sqm-push { margin-left: auto; margin-right: 0; }
.sqm-intro { color: #555; margin: 0 0 12px; }
.sqm-tips ul { margin: 4px 0 0 18px; }
.sqm-status-main { display: flex; align-items: center; padding: 12px 14px; }
.sqm-status-main .label { flex: none; margin-right: 12px; padding: 3px 10px; font-size: 12px; text-transform: capitalize; }
.sqm-stats { display: flex; border-top: 1px solid #eee; }
.sqm-stats > div { flex: 1; padding: 8px 14px; }
.sqm-stats > div + div { border-left: 1px solid #eee; }
.sqm-key { display: block; color: #888; font-size: 11px; text-transform: uppercase; }
.sqm-nat { border-top: 1px solid #eee; padding: 8px 14px; }
.sqm-nat .sqm-key { margin-bottom: 1px; }
.sqm-nat.sqm-warn { background: #fcf8e3; }
.sqm-error { border-top: 1px solid #eed3d7; background: #f2dede; color: #b94a48; padding: 8px 14px; word-wrap: break-word; }
#sqmSettings.sqm-off { opacity: 0.55; }
.sqm-body { padding: 10px 14px; border-top: 1px solid #eee; }
.sqm-toolbar { display: flex; align-items: center; margin-bottom: 10px; }
.sqm-toolbar select { flex: 1; min-width: 0; margin: 0 8px 0 0; }
.sqm-toolbar .btn { flex: none; margin-left: 4px; }
.sqm-clients { margin: 0; }
.sqm-clients td { vertical-align: middle; }
.sqm-clients input[type="text"] { margin: 0; }
.sqm-empty { border: 1px dashed #ccc; border-radius: 4px; padding: 16px; text-align: center; color: #888; }
</style>

<script type="text/javascript" src="/jquery.js"></script>
<script type="text/javascript" src="/bootstrap/js/bootstrap.min.js"></script>
<script type="text/javascript" src="/state.js"></script>
<script type="text/javascript" src="/general.js"></script>
<script type="text/javascript" src="/popup.js"></script>
<script type="text/javascript" src="/client_function.js"></script>
<script>
<% login_state_hook(); %>

var ipmonitor = [<% get_static_client(); %>];
var wireless = {<% wl_auth_list(); %>};
var clients_info = getclients(1, 0);
var actionPending = false;
var actionFinished = false;
var formDirty = false;

function initial() {
    show_banner(1);
    show_menu(5, 19);
    show_footer();
    buildClientPicker();
    loadSavedClients();
    updateClientView();
    fixStatus();
    updateUi();
    bindDirtyTracking();

    if (typeof sw_mode !== 'undefined' && sw_mode == '3') {
        var notice = document.getElementById('sqm_ap_notice');
        if (notice)
            notice.style.display = '';
        var enable = document.getElementById('sqmEnable');
        if (enable)
            enable.disabled = true;
        ['sqmSaveBtn', 'sqmDisableBtn'].forEach(function(id) {
            var btn = document.getElementById(id);
            if (btn) {
                btn.disabled = true;
                btn.title = 'SQM/QoS is not supported in AP mode';
            }
        });
    }
}

function bindDirtyTracking() {
    if (!document.form)
        return;
    document.form.addEventListener('input', function() { formDirty = true; });
    document.form.addEventListener('change', function() { formDirty = true; });
}

function escapeHtml(s) {
    return String(s).replace(/&/g, '&amp;').replace(/</g, '&lt;').replace(/>/g, '&gt;');
}

function isValidIPv4(ip) {
    var p = ip.split('.');
    if (p.length !== 4)
        return false;
    for (var i = 0; i < 4; i++) {
        if (!/^(0|[1-9][0-9]{0,2})$/.test(p[i]))
            return false;
        var n = parseInt(p[i], 10);
        if (n < 0 || n > 255)
            return false;
    }
    return parseInt(p[0], 10) > 0;
}

function normMbps(v) {
    var n = parseFloat(v);
    if (!isFinite(n) || n < 0)
        n = 0;
    if (n > 10000)
        n = 10000;
    return String(Math.round(n * 1000) / 1000);
}

function updateClientView() {
    var tbody = document.getElementById('clientRows');
    var n = tbody ? tbody.rows.length : 0;
    document.getElementById('sqmClientsTable').style.display = n ? '' : 'none';
    document.getElementById('sqmClientsEmpty').style.display = n ? 'none' : '';
    document.getElementById('sqmClientCount').innerHTML = n + ' of 32';
}

function createCell(input) {
    var td = document.createElement('td');
    td.appendChild(input);
    return td;
}

function addClientRow(ip, up) {
    var tbody = document.getElementById('clientRows');
    if (!tbody)
        return;
    if (tbody.rows.length >= 32) {
        alert('At most 32 per-client limits are supported.');
        return;
    }

    var tr = document.createElement('tr');

    var ipInput = document.createElement('input');
    ipInput.type = 'text';
    ipInput.className = 'input-medium sqm-client-ip';
    ipInput.placeholder = '192.168.1.10';
    ipInput.value = ip || '';
    tr.appendChild(createCell(ipInput));

    var upInput = document.createElement('input');
    upInput.type = 'text';
    upInput.className = 'input-mini sqm-client-up';
    upInput.placeholder = '0';
    upInput.value = up || '';
    tr.appendChild(createCell(upInput));

    var td = document.createElement('td');
    var btn = document.createElement('button');
    btn.type = 'button';
    btn.className = 'btn btn-mini';
    btn.title = 'Remove this limit';
    btn.setAttribute('aria-label', 'Remove this limit');
    btn.innerHTML = '<i class="icon-trash"></i>';
    btn.onclick = function() {
        tbody.removeChild(tr);
        formDirty = true;
        updateClientView();
    };
    td.appendChild(btn);
    tr.appendChild(td);

    tbody.appendChild(tr);
    formDirty = true;
    updateClientView();
}

function loadSavedClients() {
    var raw = document.getElementById('sqmClientsValue');
    if (!raw || !raw.value)
        return;
    var lines = raw.value.split(/\r?\n/);
    for (var i = 0; i < lines.length; i++) {
        var line = lines[i].replace(/^\s+|\s+$/g, '');
        if (!line)
            continue;
        var p = line.split('|');
        addClientRow(p[0] || '', p[1] || '');
    }
    formDirty = false;
}

function buildClientPicker() {
    var sel = document.getElementById('clientPicker');
    if (!sel)
        return;
    sel.options.length = 0;
    var opt = document.createElement('option');
    opt.value = '';
    opt.text = clients_info.length ? 'Select a connected client...' : 'No connected clients found';
    sel.add(opt, null);
    for (var i = 0; i < clients_info.length; i++) {
        var ip = clients_info[i][1];
        if (!ip)
            continue;
        opt = document.createElement('option');
        opt.value = ip;
        opt.text = ip + '  ' + (clients_info[i][0] || '*') + '  [' + (clients_info[i][2] || '') + ']';
        sel.add(opt, null);
    }
}

function addSelectedClient() {
    var sel = document.getElementById('clientPicker');
    if (!sel || !sel.value) {
        alert('Select a connected client first.');
        return;
    }
    addClientRow(sel.value, '');
    sel.value = '';
}

function collectClients() {
    var tbody = document.getElementById('clientRows');
    var rows = tbody ? tbody.rows : [];
    var out = [];
    var seen = {};

    for (var i = 0; i < rows.length; i++) {
        var ipEl = rows[i].querySelector('.sqm-client-ip');
        var upEl = rows[i].querySelector('.sqm-client-up');
        if (!ipEl || !upEl)
            continue;

        var ip = ipEl.value.replace(/^\s+|\s+$/g, '');
        var up = upEl.value.replace(/^\s+|\s+$/g, '');

        if (!ip && !up)
            continue;
        if (!ip) {
            alert('A per-client row has a limit but no IP address.');
            ipEl.focus();
            return false;
        }
        if (!isValidIPv4(ip)) {
            alert('Invalid IPv4 address: ' + ip);
            ipEl.focus();
            return false;
        }
        if (seen[ip]) {
            alert('Duplicate client IP: ' + ip);
            ipEl.focus();
            return false;
        }
        if (up && !/^[0-9]+(\.[0-9]+)?$/.test(up)) {
            alert('The upload limit must be a number in Mbit/s: ' + ip);
            return false;
        }
        var u = parseFloat(up || '0');
        if (!isFinite(u) || u < 0 || u > 10000) {
            alert('The upload limit must be between 0 and 10000 Mbit/s: ' + ip);
            return false;
        }
        seen[ip] = true;
        out.push(ip + '|' + normMbps(up || '0'));
    }

    document.getElementById('sqmClientsValue').value = out.join('\n');
    return true;
}

function validateSettings() {
    var enable = document.form.sqm_enable.value;
    var upRaw = document.form.sqm_upload_mbps.value.replace(/^\s+|\s+$/g, '') || '0';
    var downRaw = document.form.sqm_download_mbps.value.replace(/^\s+|\s+$/g, '') || '0';
    var overheadRaw = document.form.sqm_overhead.value.replace(/^\s+|\s+$/g, '') || '95';
    var dlShape = document.form.sqm_download_shape.value;

    if (!/^[0-9]+(\.[0-9]+)?$/.test(upRaw) || !/^[0-9]+(\.[0-9]+)?$/.test(downRaw)) {
        alert('WAN speeds must be numbers in Mbit/s.');
        return false;
    }
    var up = parseFloat(upRaw);
    var down = parseFloat(downRaw);
    var overhead = parseInt(overheadRaw, 10);

    if (!isFinite(up) || !isFinite(down) || up < 0 || down < 0 || up > 10000 || down > 10000) {
        alert('WAN speeds must be between 0 and 10000 Mbit/s.');
        return false;
    }
    if (enable === '1' && up <= 0 && (dlShape !== '1' || down <= 0)) {
        alert('Set the measured WAN upload speed, or enable download shaping with a download speed.');
        return false;
    }
    if (!/^[0-9]+$/.test(overheadRaw) || !isFinite(overhead) || overhead < 50 || overhead > 100) {
        alert('The shaping percentage must be between 50 and 100.');
        return false;
    }
    document.form.sqm_upload_mbps.value = normMbps(upRaw);
    document.form.sqm_download_mbps.value = normMbps(downRaw);
    document.form.sqm_overhead.value = String(overhead);
    return true;
}

function submitRaw(script) {
    if (!login_safe())
        return;
    showLoading();
    document.form.action_mode.value = ' Apply ';
    document.form.action_script.value = script;
    document.form.current_page.value = 'Advanced_SQM_Content.asp';
    document.form.next_page.value = '';
    actionPending = true;
    actionFinished = false;
    document.form.submit();
}

function submitAction(script) {
    if (!collectClients() || !validateSettings())
        return;
    submitRaw(script);
}

function saveSettings() {
    if (typeof sw_mode !== 'undefined' && sw_mode == '3') {
        alert('SQM/QoS is not supported in AP mode. Configure QoS on the main router.');
        return;
    }
    submitAction('sqm_save.sh');
}

function stopSqm() {
    if (typeof sw_mode !== 'undefined' && sw_mode == '3') {
        alert('SQM/QoS is not supported in AP mode. Configure QoS on the main router.');
        return;
    }
    if (!confirm('Disable SQM and remove all shaping rules?'))
        return;
    document.form.sqm_enable.value = '0';
    // Keep the saved per-client list; do not require the edited rows to be valid.
    submitRaw('sqm_save.sh');
}

function refreshPage() {
    if (formDirty && !confirm('Discard unsaved changes?'))
        return;
    location.reload();
}

function actionComplete() {
    if (actionFinished || !actionPending)
        return;
    actionFinished = true;
    actionPending = false;
    formDirty = false;
    setTimeout(function() { location.reload(); }, 1500);
}

function updateUi() {
    var enable = document.form.sqm_enable.value === '1';
    var box = document.getElementById('sqmSettings');
    if (box) {
        box.className = enable ? '' : 'sqm-off';
    }
}

function fixStatus() {
    var state = document.getElementById('sqmState');
    if (state && !state.innerHTML.trim())
        state.innerHTML = 'disabled';
    if (state) {
        var text = state.innerHTML.trim().toLowerCase();
        if (/^(error|fail)/.test(text))
            state.className = 'label label-important';
        else if (/^(running|active|enabled)/.test(text))
            state.className = 'label label-success';
    }
    var summary = document.getElementById('sqmSummary');
    if (summary && !summary.innerHTML.trim())
        summary.innerHTML = 'SQM is disabled';
    var applied = document.getElementById('sqmApplied');
    if (applied && !applied.innerHTML.trim())
        applied.innerHTML = 'never';
    var speed = document.getElementById('sqmLinkSpeed');
    if (speed) {
        var s = speed.innerHTML.trim();
        if (!s || s === 'unknown' || s === '-1') {
            speed.innerHTML = 'unknown';
            var unit = document.getElementById('sqmLinkSpeedUnit');
            if (unit)
                unit.style.display = 'none';
        }
    }
    var rules = document.getElementById('sqmRules');
    if (rules && !rules.innerHTML.trim())
        rules.innerHTML = '0';
    var err = document.getElementById('sqmError');
    if (err && !err.innerHTML.trim()) {
        var row = document.getElementById('sqmErrorRow');
        if (row)
            row.style.display = 'none';
    }

    var hwNat = document.getElementById('sqmHwNat');
    if (hwNat) {
        var mode = '<% nvram_get_x("", "hw_nat_mode"); %>';
        if (mode === '2') {
            hwNat.innerHTML = 'Disabled (best for SQM)';
        } else {
            document.getElementById('sqmHwNatRow').className = 'sqm-nat sqm-warn';
            hwNat.innerHTML = 'Enabled &mdash; offloaded flows may bypass SQM. ' +
                'Set <strong>Advanced &rarr; WAN &rarr; Hardware NAT</strong> to ' +
                '<strong>Disable (Slow)</strong> for full shaping.';
        }
    }
}
</script>
</head>

<body onload="initial();" onUnLoad="return unload_body();">

<div class="wrapper">
    <div class="container-fluid" style="padding-right: 0px">
        <div class="row-fluid">
            <div class="span3"><center><div id="logo"></div></center></div>
            <div class="span9">
                <div id="TopBanner"></div>
            </div>
        </div>
    </div>

    <div id="Loading" class="popup_bg"></div>

    <iframe name="hidden_frame" id="hidden_frame" src="" width="0" height="0" frameborder="0" onload="actionComplete();"></iframe>
    <form method="post" name="form" id="ruleForm" action="/start_apply.htm" target="hidden_frame">
    <input type="hidden" name="current_page" value="Advanced_SQM_Content.asp">
    <input type="hidden" name="next_page" value="">
    <input type="hidden" name="next_host" value="">
    <input type="hidden" name="sid_list" value="General;">
    <input type="hidden" name="group_id" value="">
    <input type="hidden" name="action_mode" value="">
    <input type="hidden" name="action_script" value="">

    <div class="container-fluid">
        <div class="row-fluid">
            <div class="span3">
                <div class="well sidebar-nav side_nav" style="padding: 0px;">
                    <ul id="mainMenu" class="clearfix"></ul>
                    <ul class="clearfix">
                        <li><div id="subMenu" class="accordion"></div></li>
                    </ul>
                </div>
            </div>

            <div class="span9">
                <div class="row-fluid">
                    <div class="span12">
                        <div class="box well grad_colour_dark_blue">
                            <h2 class="box_head round_top"><i class="icon-tasks icon-white"></i> SQM / QoS</h2>
                            <div class="round_bottom">
                                <div class="row-fluid">
                                    <div id="tabMenu" class="submenuBlock"></div>
                                    <div class="sqm-ui">
                                        <p class="sqm-intro">
                                            <strong>SQM keeps latency low when the connection is busy.</strong>
                                            It does not increase download speed or audio bitrate. Pick the highest
                                            quality in your music app; SQM prevents stutter when downloads, updates or
                                            other devices compete for the line.
                                        </p>

                                        <div id="sqm_ap_notice" class="alert" style="display:none;">
                                            <strong>AP mode:</strong> SQM/QoS needs a routed WAN interface. This AP bridges traffic to the main router, so SQM cannot control the internet connection reliably. Configure QoS on the main router instead.
                                        </div>

                                        <div class="sqm-card">
                                            <div class="sqm-card-head"><h3>Status</h3>
                                                <button type="button" class="btn btn-mini" onclick="refreshPage();"><i class="icon-refresh"></i> Refresh</button>
                                            </div>
                                            <div class="sqm-status-main">
                                                <span id="sqmState" class="label"><% nvram_get_x("", "sqm_status"); %></span>
                                                <span id="sqmSummary"><% nvram_get_x("", "sqm_summary"); %></span>
                                            </div>
                                            <div class="sqm-stats">
                                                <div><span class="sqm-key">Last applied</span><span id="sqmApplied"><% nvram_get_x("", "sqm_applied"); %></span></div>
                                                <div><span class="sqm-key">WAN link speed</span><span id="sqmLinkSpeed"><% nvram_get_x("", "sqm_link_speed"); %></span><span id="sqmLinkSpeedUnit"> Mbit/s</span></div>
                                                <div><span class="sqm-key">Active rules</span><span id="sqmRules"><% nvram_get_x("", "sqm_rule_count"); %></span></div>
                                            </div>
                                            <div class="sqm-nat" id="sqmHwNatRow"><span class="sqm-key">Hardware NAT offload</span><span id="sqmHwNat">checking...</span></div>
                                            <div class="sqm-error" id="sqmErrorRow"><strong>Last error:</strong> <span id="sqmError"><% nvram_get_x("", "sqm_last_error"); %></span></div>
                                        </div>
                                        <div class="sqm-card">
                                            <div class="sqm-card-head"><h3>General</h3></div>
                                            <div class="sqm-row">
                                                <div class="sqm-label">
                                                    <label for="sqmEnable">Enable SQM / QoS</label>
                                                </div>
                                                <div class="sqm-control">
                                                    <select name="sqm_enable" id="sqmEnable" onchange="updateUi();">
                                                        <option value="0" <% nvram_match_x("", "sqm_enable", "0", "selected"); %>>Disabled</option>
                                                        <option value="1" <% nvram_match_x("", "sqm_enable", "1", "selected"); %>>Enabled</option>
                                                    </select>
                                                </div>
                                            </div>
                                        </div>

                                        <div id="sqmSettings">
                                        <div class="sqm-card">
                                            <div class="sqm-card-head"><h3>WAN speed and shaping</h3></div>
                                            <div class="sqm-row">
                                                <div class="sqm-label">
                                                    <label for="sqm_upload_mbps">WAN upload speed</label>
                                                    <span class="sqm-hint">Measured upload speed of your internet connection.</span>
                                                </div>
                                                <div class="sqm-control">
                                                    <div class="input-append">
                                                        <input type="text" name="sqm_upload_mbps" id="sqm_upload_mbps" value="<% nvram_get_x("", "sqm_upload_mbps"); %>" placeholder="e.g. 100"><span class="add-on">Mbit/s</span>
                                                    </div>
                                                </div>
                                            </div>
                                            <div class="sqm-row">
                                                <div class="sqm-label">
                                                    <label for="sqm_download_mbps">WAN download speed</label>
                                                    <span class="sqm-hint">Leave 0 to shape upload only.</span>
                                                </div>
                                                <div class="sqm-control">
                                                    <div class="input-append">
                                                        <input type="text" name="sqm_download_mbps" id="sqm_download_mbps" value="<% nvram_get_x("", "sqm_download_mbps"); %>" placeholder="e.g. 500"><span class="add-on">Mbit/s</span>
                                                    </div>
                                                </div>
                                            </div>
                                            <div class="sqm-row">
                                                <div class="sqm-label">
                                                    <label for="sqm_overhead">Shaping percentage</label>
                                                    <span class="sqm-hint">Percentage of the measured speed. 90&ndash;95 is recommended.</span>
                                                </div>
                                                <div class="sqm-control">
                                                    <div class="input-append">
                                                        <input type="text" name="sqm_overhead" id="sqm_overhead" value="<% nvram_get_x("", "sqm_overhead"); %>" placeholder="95"><span class="add-on">%</span>
                                                    </div>
                                                </div>
                                            </div>
                                            <div class="sqm-row">
                                                <div class="sqm-label">
                                                    <label for="sqm_download_shape">Download shaping</label>
                                                    <span class="sqm-hint">Upload shaping has the biggest effect on latency and uses little CPU.</span>
                                                </div>
                                                <div class="sqm-control">
                                                    <select name="sqm_download_shape" id="sqm_download_shape">
                                                        <option value="1" <% nvram_match_x("", "sqm_download_shape", "1", "selected"); %>>Enabled (recommended)</option>
                                                        <option value="0" <% nvram_match_x("", "sqm_download_shape", "0", "selected"); %>>Disabled</option>
                                                    </select>
                                                </div>
                                            </div>
                                        </div>
                                        <div class="alert sqm-tips">
                                            <strong>Tuning tips</strong>
                                            <ul>
                                                <li>Set the speeds to about <strong>90&ndash;95%</strong> of a speed test result.</li>
                                                <li>Download shaping uses the IFB device and needs more CPU. On the MT7621, a few hundred Mbit/s is a realistic shaping ceiling.</li>
                                                <li>If shaping has no effect, disable <strong>Hardware NAT</strong> under <strong>Advanced &rarr; WAN</strong>.</li>
                                            </ul>
                                        </div>
                                        <div class="sqm-card">
                                            <div class="sqm-card-head"><h3>Per-client upload limits</h3><span id="sqmClientCount" class="sqm-hint"></span></div>
                                            <div class="sqm-body">
                                                <p class="sqm-hint" style="margin-bottom: 10px;">
                                                    Optional upload caps in Mbit/s. 0 means no limit. The WAN upload
                                                    speed must be set for these to take effect. Use Static DHCP so a
                                                    client keeps the same address. Download traffic is shared and kept
                                                    fair by <code>fq_codel</code>; per-client download caps are not
                                                    available in this version.
                                                </p>
                                                <div class="sqm-toolbar">
                                                    <select id="clientPicker" aria-label="Connected client"></select>
                                                    <button type="button" class="btn" onclick="addSelectedClient();"><i class="icon-plus"></i> Add client</button>
                                                    <button type="button" class="btn" onclick="addClientRow('', '');">Add empty row</button>
                                                </div>
                                                <div id="sqmClientsEmpty" class="sqm-empty">No per-client limits. Add a client to cap its upload speed.</div>
                                                <table id="sqmClientsTable" class="table table-bordered table-condensed sqm-clients">
                                                    <thead>
                                                        <tr>
                                                            <th>Client IP</th>
                                                            <th>Upload limit (Mbit/s)</th>
                                                            <th width="32"></th>
                                                        </tr>
                                                    </thead>
                                                    <tbody id="clientRows"></tbody>
                                                </table>
                                                <textarea name="sqm_clients" id="sqmClientsValue" style="display:none;"><% nvram_get_x("", "sqm_clients"); %></textarea>
                                            </div>
                                        </div>
                                        </div>

                                        <div class="sqm-actions">
                                            <button type="button" id="sqmSaveBtn" class="btn btn-primary" onclick="saveSettings();"><i class="icon-ok icon-white"></i> Save &amp; apply</button>
                                            <button type="button" id="sqmDisableBtn" class="btn btn-danger sqm-push" onclick="stopSqm();"><i class="icon-stop icon-white"></i> Disable SQM</button>
                                        </div>
                                    </div>
                                </div>
                            </div>
                        </div>
                    </div>
                </div>
            </div>
        </div>
        <div id="footer"></div>
    </div>
    </form>
</div>
</body>
</html>
