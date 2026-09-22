# encoding: UTF-8

module TagApplier
  module UI
    class TagHelperDialog
      MIN_WIDTH = 860
      MIN_HEIGHT = 520

      def initialize(app)
        @app = app
      end

      def show
        @dialog = nil unless dialog_visible?
        dialog.show
        schedule_payload(@app.apply_payload)
      end

      def show_with_payload(payload)
        @dialog = nil unless dialog_visible?
        dialog.show
        schedule_payload(payload)
      end

      def refresh(payload = @app.apply_payload)
        return unless @dialog

        push_payload(payload)
      end

      def close
        @dialog.close if dialog_visible?
        @dialog = nil
      end

      private

      def dialog
        @dialog ||= begin
          dlg = ::UI::HtmlDialog.new(
            dialog_title: 'TAG Applier',
            preferences_key: 'TagApplier.ApplyDialog',
            scrollable: true,
            resizable: false,
            width: MIN_WIDTH,
            height: MIN_HEIGHT,
            style: ::UI::HtmlDialog::STYLE_UTILITY
          )
          dlg.set_html(html)
          register_callbacks(dlg)
          dlg
        end
      end

      def register_callbacks(dlg)
        dlg.add_action_callback('ready') { schedule_payload(@app.apply_payload) }
        dlg.add_action_callback('optionsChanged') do |_context, json|
          push_options(@app.options_for(JSON.parse(json)))
        end
        dlg.add_action_callback('applyTag') do |_context, json|
          result = @app.apply_from_ui(JSON.parse(json))
          execute("window.TagApplier.applyResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('setOutlinerAutoOrganize') do |_context, value|
          @app.set_outliner_auto_organize(value)
        end
        dlg.add_action_callback('setDivision') do |_context, json|
          result = @app.set_division(JSON.parse(json))
          execute("window.TagApplier.divisionResult(#{JSON.generate(result)})")
        end
        dlg.add_action_callback('openSettings') do
          puts '[TAG Applier] open settings requested'
          @app.show_settings_dialog
        end
        dlg.add_action_callback('enforceMinSize') do
          width, height = dlg.get_size
          next if width == MIN_WIDTH && height == MIN_HEIGHT

          dlg.set_size(MIN_WIDTH, MIN_HEIGHT)
        end
      end

      def push_payload(payload)
        execute("window.TagApplier.init(#{JSON.generate(payload)})")
      end

      def push_options(payload)
        execute("window.TagApplier.updateOptions(#{JSON.generate(payload)})")
      end

      def execute(script)
        @dialog.execute_script(script) if @dialog
      end

      def dialog_visible?
        @dialog && @dialog.visible?
      rescue StandardError
        false
      end

      def schedule_payload(payload)
        push_payload(payload)
        return unless defined?(::UI) && ::UI.respond_to?(:start_timer)

        ::UI.start_timer(0.1, false) { push_payload(payload) }
      end

      def html
        <<~HTML
          <!doctype html>
          <html lang="ko">
          <head>
            <meta charset="utf-8">
            <style>
:root {
  color-scheme: light;
  --border: #e2e8f0;
  --border-focus: #6366f1;
  --text: #0f172a;
  --muted: #64748b;
  --primary: #6366f1;
  --primary-dark: #4f46e5;
  --primary-light: #eef2ff;
  --surface: #f8fafc;
  --surface-card: #ffffff;
  --accent: #f59e0b;
  --success: #10b981;
  --danger-bg: #fef2f2;
  --danger-text: #b91c1c;
  --radius: 6px;
  --shadow-sm: 0 1px 3px rgba(0,0,0,0.06), 0 1px 2px rgba(0,0,0,0.04);
  --shadow: 0 4px 12px rgba(0,0,0,0.08);
}
body.theme-dark {
  color-scheme: dark;
  --border: #30363d;
  --border-focus: #58a6ff;
  --text: #c9d1d9;
  --muted: #8b949e;
  --primary: #58a6ff;
  --primary-dark: #1f6feb;
  --primary-light: #0d419d;
  --surface: #0d1117;
  --surface-card: #161b22;
  --accent: #d29922;
  --success: #3fb950;
  --danger-bg: #490202;
  --danger-text: #ff7b72;
  --shadow-sm: 0 1px 3px rgba(1,4,9,0.45), 0 1px 2px rgba(1,4,9,0.35);
  --shadow: 0 4px 12px rgba(1,4,9,0.45);
}
* { box-sizing: border-box; }
body {
  margin: 0;
  padding: 14px;
  min-width: 836px;
  min-height: 496px;
  overflow-x: hidden;
  overflow-y: hidden;
  font-family: "Pretendard", "Malgun Gothic", "Apple SD Gothic Neo", sans-serif;
  font-size: 13px;
  color: var(--text);
  background: var(--surface);
}

/* ── Division row ── */
.division-row {
  display: grid;
  grid-template-columns: 70px 1fr;
  align-items: center;
  gap: 10px;
  padding: 0 0 10px;
}
.division-label {
  font-weight: 600;
  font-size: 11px;
  letter-spacing: 0.04em;
  text-transform: uppercase;
  color: var(--muted);
}
.division-value {
  min-height: 30px;
  padding: 7px 10px;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: var(--surface-card);
  color: var(--text);
  font-weight: 600;
}

/* ── Toolbar ── */
.toolbar {
  display: grid;
  grid-template-columns: minmax(130px, 0.9fr) minmax(170px, 1.2fr) minmax(176px, 0.9fr) auto;
  gap: 10px;
  align-items: end;
  padding-bottom: 12px;
  border-bottom: 1px solid var(--border);
}
.control label, .panel-title {
  display: block;
  margin-bottom: 5px;
  font-weight: 600;
  font-size: 11px;
  letter-spacing: 0.04em;
  text-transform: uppercase;
  color: var(--muted);
}
select, input {
  width: 100%;
  height: 34px;
  padding: 5px 10px;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: var(--surface-card);
  color: var(--text);
  font: inherit;
  transition: border-color 0.15s, box-shadow 0.15s;
  appearance: none;
  -webkit-appearance: none;
}
select {
  background-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='32' height='32' viewBox='0 0 32 32' fill='none' stroke='%2364748b' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'%3E%3Cg transform='scale(1.3333333333)'%3E%3Cpolyline points='6 9 12 15 18 9'%3E%3C/polyline%3E%3C/g%3E%3C/svg%3E");
  background-repeat: no-repeat;
  background-position: right 10px center;
  background-size: 12px 12px;
  padding-right: 28px;
}
select:focus, input:focus {
  outline: none;
  border-color: var(--border-focus);
  box-shadow: 0 0 0 3px rgba(99,102,241,0.12);
}

/* ── Floor range ── */
.floor-cell { min-width: 176px; }
.floor-range {
  display: flex;
  align-items: center;
  gap: 6px;
}
.floor-range[hidden], #singleFloorWrap[hidden] { display: none; }
.floor-range select { min-width: 72px; }
.separator {
  color: var(--muted);
  font-size: 16px;
  line-height: 1;
  flex-shrink: 0;
}

/* ── Content area ── */
.content {
  display: grid;
  grid-template-columns: minmax(260px, 1fr) minmax(260px, 1fr);
  gap: 12px;
  margin-top: 12px;
  height: 236px;
  min-height: 0;
}
.panel {
  min-width: 0;
  min-height: 0;
}

/* ── Minor panel (left) ── */
.minor-panel {
  display: flex;
  flex-direction: column;
  height: 100%;
  min-height: 0;
  overflow: hidden;
}
.minor-list {
  flex: 1 1 0;
  height: 0;
  min-height: 0;
  overflow-x: hidden;
  overflow-y: auto;
  scrollbar-gutter: stable;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: var(--surface-card);
  padding: 4px;
  display: flex;
  flex-wrap: wrap;
  align-content: flex-start;
  gap: 4px;
}
.minor-list::-webkit-scrollbar {
  width: 10px;
}
.minor-list::-webkit-scrollbar-track {
  background: var(--surface);
  border-radius: 999px;
}
.minor-list::-webkit-scrollbar-thumb {
  background: #cbd5e1;
  border: 2px solid var(--surface);
  border-radius: 999px;
}
.minor-list::-webkit-scrollbar-thumb:hover {
  background: #94a3b8;
}
.theme-dark .minor-list::-webkit-scrollbar-thumb {
  background: #484f58;
}
.theme-dark .minor-list::-webkit-scrollbar-thumb:hover {
  background: #6e7681;
}
.minor-item {
  height: 30px;
  padding: 0 12px;
  border: 1px solid var(--border);
  border-radius: 15px;
  background: var(--surface-card);
  color: var(--text);
  font: inherit;
  font-size: 12px;
  cursor: pointer;
  transition: all 0.12s;
  white-space: nowrap;
}
.minor-item:hover {
  background: var(--primary-light);
  border-color: var(--primary);
  color: var(--primary);
}
.minor-item.selected {
  border-color: var(--primary);
  color: #fff;
  background: var(--primary);
  font-weight: 600;
}

/* ── Search ── */
.panel-search {
  margin-bottom: 8px;
  background-image: url("data:image/svg+xml,%3Csvg xmlns='http://www.w3.org/2000/svg' width='32' height='32' viewBox='0 0 32 32' fill='none' stroke='%2364748b' stroke-width='2' stroke-linecap='round' stroke-linejoin='round'%3E%3Cg transform='scale(1.3333333333)'%3E%3Ccircle cx='11' cy='11' r='8'%3E%3C/circle%3E%3Cline x1='21' y1='21' x2='16.65' y2='16.65'%3E%3C/line%3E%3C/g%3E%3C/svg%3E");
  background-repeat: no-repeat;
  background-position: 10px center;
  background-size: 13px 13px;
  padding-left: 30px !important;
}

/* ── Right panel ── */
.candidate-wrap {
  display: grid;
  gap: 8px;
  align-content: start;
}
.facility-code {
  display: grid;
  grid-template-columns: 1fr 1fr;
  align-items: end;
  gap: 8px;
}
.facility-code[hidden] { display: none; }
.facility-code .prefix {
  height: 34px;
  padding: 8px 10px;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: var(--surface);
  color: var(--muted);
  white-space: nowrap;
  font-size: 12px;
  font-family: "Consolas", "Courier New", monospace;
}
.facility-code input { text-align: center; }

/* ── Remarks ── */
.remarks {
  min-height: 44px;
  padding: 9px 10px;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: var(--surface-card);
  color: #475569;
  line-height: 1.5;
  font-size: 12px;
}
.theme-dark .remarks { color: var(--text); }
.remarks:empty::before {
  content: "비고 없음";
  color: #cbd5e1;
}

/* ── Status ── */
.status {
  height: 38px;
  min-height: 38px;
  padding: 0 12px;
  border-radius: var(--radius);
  background: var(--surface-card);
  border: 1px solid var(--border);
  color: var(--muted);
  line-height: 38px;
  font-size: 12px;
}
.status.none {
  color: var(--danger-text);
  background: var(--danger-bg);
  border-color: #fecaca;
}
.status.disabled {
  color: var(--muted);
  background: var(--surface);
}

/* ── Apply button ── */
button.primary {
  min-width: 100px;
  height: 34px;
  border: 0;
  border-radius: var(--radius);
  background: var(--primary);
  color: #fff;
  font-weight: 700;
  font-size: 13px;
  cursor: pointer;
  letter-spacing: 0.02em;
  transition: background 0.15s, transform 0.1s, box-shadow 0.15s;
  box-shadow: 0 2px 8px rgba(99,102,241,0.3);
}
button.primary:hover {
  background: var(--primary-dark);
  box-shadow: 0 4px 12px rgba(99,102,241,0.4);
  transform: translateY(-1px);
}
button.primary:active { transform: translateY(0); }
button.primary:disabled {
  background: #cbd5e1;
  box-shadow: none;
  cursor: default;
  transform: none;
}

/* ── Bottom bar ── */
.message {
  color: var(--success);
  font-size: 12px;
  font-weight: 500;
}
.message:empty { display: none; }
.bottom-bar {
  display: grid;
  grid-template-columns: minmax(0, 1fr) minmax(0, 1fr) 38px;
  grid-template-rows: auto 38px auto;
  gap: 8px;
  align-items: start;
  margin-top: 10px;
}
.status-label {
  color: var(--muted);
  font-size: 10px;
  font-weight: 700;
  letter-spacing: 0.04em;
  text-transform: uppercase;
}
.status-header {
  display: flex;
  align-items: center;
  justify-content: space-between;
  min-height: 14px;
}
.switch {
  display: inline-flex;
  align-items: center;
  gap: 5px;
  color: var(--muted);
  font-size: 10px;
  font-weight: 700;
  letter-spacing: 0.02em;
  cursor: pointer;
  user-select: none;
}
.switch-label {
  color: var(--muted);
}
.switch input {
  position: absolute;
  opacity: 0;
  width: 1px;
  height: 1px;
}
.switch-track {
  position: relative;
  width: 34px;
  height: 18px;
  border-radius: 999px;
  background: #cbd5e1;
  transition: background 0.15s;
}
.switch-track::after {
  content: "";
  position: absolute;
  top: 2px;
  left: 2px;
  width: 14px;
  height: 14px;
  border-radius: 999px;
  background: #fff;
  box-shadow: 0 1px 2px rgba(15,23,42,0.25);
  transition: transform 0.15s;
}
.switch input:checked + .switch-track {
  background: var(--primary);
}
.switch input:checked + .switch-track::after {
  transform: translateX(16px);
}
.switch-text {
  min-width: 20px;
  text-align: left;
}
.status-value {
  height: 38px;
  min-height: 38px;
  overflow: hidden;
  text-overflow: ellipsis;
  white-space: nowrap;
}
.icon-button {
  width: 38px;
  height: 38px;
  grid-column: 3;
  grid-row: 2;
  border: 1px solid var(--border);
  border-radius: var(--radius);
  background: var(--surface-card);
  color: #64748b;
  font-size: 16px;
  line-height: 1;
  cursor: pointer;
  transition: all 0.15s;
  box-shadow: var(--shadow-sm);
}
.message {
  grid-column: 1 / 3;
}
.theme-dark .icon-button { color: var(--muted); }
.icon-button:hover {
  background: var(--primary-light);
  border-color: var(--primary);
  color: var(--primary);
}
@media (max-width: 680px) {
  .toolbar { grid-template-columns: 1fr 1fr; }
  .content { grid-template-columns: 1fr; }
}

              </style>
          </head>
          <body>
            <div class="division-row">
              <div class="division-label">구분</div>
              <select id="division" class="division-value"></select>
            </div>
            <div class="toolbar">
              <div class="control">
                <label for="majorCategory">대분류</label>
                <select id="majorCategory"></select>
              </div>
              <div class="control">
                <label for="minorCategory">중분류</label>
                <select id="minorCategory"></select>
              </div>
              <div class="control floor-cell">
                <label>층</label>
                <div id="singleFloorWrap">
                  <select id="floor"></select>
                </div>
                <div id="rangeFloorWrap" class="floor-range" hidden>
                  <select id="fromFloor"></select>
                  <span class="separator">~</span>
                  <select id="toFloor"></select>
                </div>
              </div>
              <button id="apply" class="primary" type="button">Apply</button>
            </div>

            <div class="content">
              <div class="panel minor-panel">
                <div class="panel-title">중분류</div>
                <input id="minorSearch" class="panel-search" type="search" autocomplete="off">
                <div id="minorList" class="minor-list"></div>
              </div>
              <div class="panel candidate-wrap">
                <div>
                  <label class="panel-title" for="candidate">TAG 후보</label>
                  <select id="candidate"></select>
                </div>
                <div id="facilityCodeWrap" class="facility-code" hidden>
                  <div>
                    <label class="panel-title" for="facilityCodeSuffix">시설구분</label>
                    <div id="facilityCodePrefix" class="prefix">RM_</div>
                  </div>
                  <input id="facilityCodeSuffix" type="number" min="0" max="99" step="1">
                </div>
                <div>
                  <div class="panel-title">비고</div>
                  <div id="remarks" class="remarks"></div>
                </div>
              </div>
            </div>
            <div class="bottom-bar">
              <div class="status-label">TAG</div>
              <div class="status-header">
                <div class="status-label">OUTLINER</div>
                      <label class="switch" title="Outliner 자동 정리">
                        <span class="switch-label">자동 정리</span>
                        <input id="outlinerAutoOrganize" type="checkbox">
                        <span class="switch-track"></span>
                        <span id="outlinerAutoText" class="switch-text">ON</span>
                </label>
              </div>
              <div></div>
              <div id="status" class="status status-value"></div>
              <div id="outlinerStatus" class="status status-value"></div>
              <button id="settings" class="icon-button" type="button" title="Settings">⚙</button>
              <div id="message" class="message"></div>
            </div>

            <script>
              #{File.read(File.join(__dir__, 'external_file_drop_guard.js'), encoding: 'UTF-8')}

              initExternalFileDropGuard();

              window.TagApplier = (() => {
                const state = {};
                let payload = null;
                let minorCategories = [];

                const el = (id) => document.getElementById(id);

                function optionValue(value) {
                  return value && typeof value === "object" ? String(value.value || value.code || "") : String(value);
                }

                function optionLabel(value) {
                  return value && typeof value === "object" ? String(value.label || value.name || value.code || "") : String(value);
                }

                function optionValues(values) {
                  return values.map(optionValue);
                }

                function setOptions(select, values, selected) {
                  select.innerHTML = "";
                  values.forEach((value) => {
                    const option = document.createElement("option");
                    option.value = optionValue(value);
                    option.textContent = optionLabel(value);
                    option.selected = option.value === selected;
                    select.appendChild(option);
                  });
                  const valuesOnly = optionValues(values);
                  if (!valuesOnly.includes(select.value) && values.length > 0) {
                    select.value = valuesOnly[0];
                  }
                  return select.value;
                }

                function readState() {
                  const nextState = {
                    major_code: el("majorCategory").value,
                    major_category: el("majorCategory").selectedOptions[0] ? el("majorCategory").selectedOptions[0].textContent : "",
                    minor_category: el("minorCategory").value || state.minor_category || "",
                    floor: el("floor").value,
                    from_floor: el("fromFloor").value,
                    to_floor: el("toFloor").value,
                    facility_code_suffix: normalizeFacilitySuffix(el("facilityCodeSuffix").value),
                    selected_tag_name: el("candidate").value,
                    outliner_auto_organize: el("outlinerAutoOrganize").checked
                  };
                  Object.assign(state, nextState);
                  return nextState;
                }

                function normalizeFacilitySuffix(value) {
                  if (value === null || value === undefined || value === "") return "";
                  const parsed = Number.parseInt(String(value), 10);
                  if (Number.isNaN(parsed)) return "";
                  return String(Math.max(0, Math.min(99, parsed))).padStart(2, "0");
                }

                function requestOptions() {
                  if (window.sketchup) {
                    window.sketchup.optionsChanged(JSON.stringify(readState()));
                  }
                }

                function syncLatestOptions() {
                  requestOptions();
                }

                function renderMinorList() {
                  const keyword = el("minorSearch").value.trim().toLowerCase();
                  const list = el("minorList");
                  list.innerHTML = "";
                  minorCategories
                    .filter((name) => name.toLowerCase().includes(keyword))
                    .forEach((name) => {
                      const button = document.createElement("button");
                      button.type = "button";
                      button.className = "minor-item" + (name === state.minor_category ? " selected" : "");
                      button.textContent = name;
                      button.onclick = () => {
                        state.minor_category = name;
                        state.facility_code_suffix = "";
                        el("minorCategory").value = name;
                        renderMinorList();
                        requestOptions();
                      };
                      list.appendChild(button);
                    });
                }

                function renderResolution(resolution) {
                  const candidate = el("candidate");
                  const apply = el("apply");
                  const status = el("status");
                  const outlinerStatus = el("outlinerStatus");
                  const candidates = resolution.candidates || [];

                  candidate.innerHTML = "";
                  candidates.forEach((tag) => {
                    const option = document.createElement("option");
                    option.value = tag.name;
                    option.textContent = tag.name;
                    option.dataset.outlinerPath = tag.outliner_path || "";
                    candidate.appendChild(option);
                  });
                  if (resolution.selected_tag_name) {
                    candidate.value = resolution.selected_tag_name;
                  }

                  apply.disabled = resolution.status === "none";
                  status.textContent = resolution.message || "";
                  status.className = "status status-value" + (resolution.status === "none" ? " none" : "");
                  outlinerStatus.className = status.className;
                  syncOutlinerPreview();
                }

                function syncOutlinerPreview() {
                  const selected = el("candidate").selectedOptions[0];
                  el("outlinerStatus").textContent = selected ? selected.dataset.outlinerPath || "" : "";
                }

                function syncOutlinerToggle(value) {
                  const enabled = value !== false;
                  el("outlinerAutoOrganize").checked = enabled;
                  el("outlinerAutoText").textContent = enabled ? "ON" : "OFF";
                  el("outlinerStatus").classList.toggle("disabled", !enabled);
                }

                function syncDivision(settings) {
                  settings = settings || {};
                  setOptions(el("division"), settings.available_divisions || [], settings.division || "");
                }

                function resolvedTheme(theme) {
                  if (theme === "dark" || theme === "light") return theme;
                  return window.matchMedia && window.matchMedia("(prefers-color-scheme: dark)").matches ? "dark" : "light";
                }

                function applyTheme(settings) {
                  const theme = settings && settings.theme ? settings.theme : "system";
                  document.body.classList.toggle("theme-dark", resolvedTheme(theme) === "dark");
                }

                function renderCategoryDetail(detail) {
                  detail = detail || {};
                  const wrap = el("facilityCodeWrap");
                  const prefix = el("facilityCodePrefix");
                  const suffix = el("facilityCodeSuffix");
                  const remarks = el("remarks");
                  const editable = detail.editable_facility_code_suffix === true;
                  const minorCode = detail.minor_code || "";
                  const prefixText = minorCode.replace(/\\d+$/, "");

                  wrap.hidden = !editable;
                  prefix.textContent = prefixText;
                  if (editable && !state.facility_code_suffix) {
                    state.facility_code_suffix = detail.default_facility_code_suffix || "";
                  }
                  suffix.value = editable ? normalizeFacilitySuffix(state.facility_code_suffix || detail.default_facility_code_suffix || "0") : "";

                  remarks.innerHTML = "";
                  (detail.remarks || []).forEach((text) => {
                    const div = document.createElement("div");
                    div.textContent = text;
                    remarks.appendChild(div);
                  });
                }

                function applyVisibility() {
                  const span = payload && payload.category_detail && payload.category_detail.floor_scope === "span";
                  el("singleFloorWrap").hidden = span;
                  el("rangeFloorWrap").hidden = !span;
                }

                function renderBase(nextPayload) {
                  payload = nextPayload;
                  applyTheme(payload.settings || {});
                  Object.assign(state, payload.selection || {});
                  state.outliner_auto_organize = payload.settings ? payload.settings.outliner_auto_organize !== false : true;
                  minorCategories = payload.minor_categories || [];

                  syncDivision(payload.settings || {});
                  syncOutlinerToggle(state.outliner_auto_organize);
                  state.major_code = setOptions(el("majorCategory"), payload.major_categories || [], state.major_code);
                  state.minor_category = setOptions(el("minorCategory"), minorCategories, state.minor_category);
                  state.floor = setOptions(el("floor"), payload.floors || [], state.floor);
                  state.from_floor = setOptions(el("fromFloor"), payload.floors || [], state.from_floor);
                  state.to_floor = setOptions(el("toFloor"), payload.floors || [], state.to_floor);
                  applyVisibility();
                  renderMinorList();
                  renderCategoryDetail(payload.category_detail || {});
                  renderResolution(payload.resolution || {});
                }

                function updateOptions(nextPayload) {
                  payload = Object.assign({}, payload || {}, nextPayload);
                  applyTheme(nextPayload.settings || (payload && payload.settings) || {});
                  Object.assign(state, nextPayload.selection || {});
                  if (nextPayload.settings && nextPayload.settings.outliner_auto_organize !== undefined) {
                    state.outliner_auto_organize = nextPayload.settings.outliner_auto_organize !== false;
                    syncOutlinerToggle(state.outliner_auto_organize);
                  }
                  minorCategories = nextPayload.minor_categories || [];
                  syncDivision(nextPayload.settings || (payload && payload.settings) || {});
                  state.major_code = setOptions(el("majorCategory"), nextPayload.major_categories || [], state.major_code);
                  state.minor_category = setOptions(el("minorCategory"), minorCategories, state.minor_category);
                  state.floor = setOptions(el("floor"), nextPayload.floors || [], state.floor);
                  state.from_floor = setOptions(el("fromFloor"), nextPayload.floors || [], state.from_floor);
                  state.to_floor = setOptions(el("toFloor"), nextPayload.floors || [], state.to_floor);
                  applyVisibility();
                  renderMinorList();
                  renderCategoryDetail(nextPayload.category_detail || {});
                  renderResolution(nextPayload.resolution || {});
                }

                function init(nextPayload) {
                  renderBase(nextPayload);
                }

                function applyResult(result) {
                  el("message").textContent = result.message || "";
                }

                function divisionResult(result) {
                  if (!result.ok) {
                    el("message").textContent = result.message || "";
                    return;
                  }
                  renderBase(result.payload || {});
                }

                let eventsBound = false;

                function bindEvents() {
                  if (eventsBound) return;
                  eventsBound = true;

                  window.addEventListener("focus", syncLatestOptions);
                  window.addEventListener("resize", () => {
                    if (window.sketchup) window.sketchup.enforceMinSize();
                  });
                  el("division").addEventListener("change", () => {
                    if (window.sketchup) window.sketchup.setDivision(JSON.stringify({ division: el("division").value }));
                  });
                  ["majorCategory", "minorCategory", "floor", "fromFloor", "toFloor", "candidate"].forEach((id) => {
                    el(id).addEventListener("change", () => {
                      if (id === "majorCategory") {
                        state.minor_category = "";
                        state.facility_code_suffix = "";
                      }
                      if (id === "minorCategory") {
                        state.minor_category = el("minorCategory").value;
                        state.facility_code_suffix = "";
                      }
                      if (id === "candidate") syncOutlinerPreview();
                      requestOptions();
                    });
                  });
                  el("facilityCodeSuffix").addEventListener("input", () => {
                    const input = el("facilityCodeSuffix");
                    if (input.value === "") {
                      state.facility_code_suffix = "";
                      requestOptions();
                      return;
                    }

                    const parsed = Number.parseInt(input.value, 10);
                    if (Number.isNaN(parsed)) {
                      state.facility_code_suffix = "";
                      input.value = "";
                    } else {
                      const bounded = Math.max(0, Math.min(99, parsed));
                      state.facility_code_suffix = String(bounded).padStart(2, "0");
                      input.value = String(bounded);
                    }
                    requestOptions();
                  });
                  el("facilityCodeSuffix").addEventListener("blur", () => {
                    const input = el("facilityCodeSuffix");
                    input.value = normalizeFacilitySuffix(input.value || "0");
                    state.facility_code_suffix = input.value;
                    requestOptions();
                  });
                  el("minorSearch").addEventListener("input", renderMinorList);
                  el("outlinerAutoOrganize").addEventListener("change", () => {
                    state.outliner_auto_organize = el("outlinerAutoOrganize").checked;
                    syncOutlinerToggle(state.outliner_auto_organize);
                    if (window.sketchup) window.sketchup.setOutlinerAutoOrganize(String(state.outliner_auto_organize));
                  });
                  ["floor", "fromFloor", "toFloor"].forEach((id) => {
                    el(id).addEventListener("mousedown", syncLatestOptions);
                    el(id).addEventListener("focus", syncLatestOptions);
                  });
                  el("apply").addEventListener("click", () => {
                    if (window.sketchup) window.sketchup.applyTag(JSON.stringify(readState()));
                  });
                  el("settings").addEventListener("click", () => {
                    if (window.sketchup) window.sketchup.openSettings();
                  });
                  if (window.sketchup) window.sketchup.ready();
                }

                if (document.readyState === "loading") {
                  document.addEventListener("DOMContentLoaded", bindEvents);
                } else {
                  bindEvents();
                }

                return { init, updateOptions, applyResult, divisionResult };
              })();
            </script>
          </body>
          </html>
        HTML
      end
    end
  end
end
