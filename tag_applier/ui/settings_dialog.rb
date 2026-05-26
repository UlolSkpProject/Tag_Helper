# encoding: UTF-8

module TagApplier
  module UI
    class SettingsDialog
      def initialize(app)
        @app = app
      end

      def show
        close
        @dialog = nil
        dialog.show
        schedule_payload(@app.settings_payload)
      end

      def close
        @dialog.close if dialog_visible?
        @dialog = nil
      end

      private

      def dialog
        @dialog ||= begin
          dlg = ::UI::HtmlDialog.new(
            dialog_title: 'TAG Applier Settings',
            preferences_key: 'TagApplier.SettingsDialog',
            scrollable: true,
            resizable: true,
            width: 520,
            height: 620,
            style: ::UI::HtmlDialog::STYLE_DIALOG
          )
          dlg.set_html(html)
          register_callbacks(dlg)
          dlg
        end
      end

      def register_callbacks(dlg)
        dlg.add_action_callback('ready') { schedule_payload(@app.settings_payload) }
        dlg.add_action_callback('saveSettings') do |_context, json|
          result = @app.save_settings(JSON.parse(json))
          execute("window.TagApplierSettings.saveResult(#{JSON.generate(result)})")
        end
      end

      def push_payload(payload)
        execute("window.TagApplierSettings.init(#{JSON.generate(payload)})")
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
              * { box-sizing: border-box; }
              body {
                margin: 0;
                padding: 16px;
                font-family: "Malgun Gothic", "Apple SD Gothic Neo", Arial, sans-serif;
                font-size: 13px;
                color: #1f2933;
                background: #fff;
              }
              .field { margin-bottom: 14px; }
              label {
                display: block;
                margin-bottom: 6px;
                font-weight: 700;
              }
              select, input {
                width: 100%;
                min-height: 34px;
                padding: 6px 8px;
                border: 1px solid #d7dce2;
                border-radius: 4px;
                font: inherit;
              }
              .counts {
                display: grid;
                grid-template-columns: 1fr 1fr;
                gap: 10px;
              }
              .floor-preview {
                min-height: 34px;
                padding: 8px;
                border: 1px solid #d7dce2;
                border-radius: 4px;
                background: #f8fafc;
                color: #475569;
                line-height: 1.5;
              }
              .actions {
                display: flex;
                justify-content: flex-end;
                margin-top: 18px;
              }
              button {
                min-width: 110px;
                min-height: 36px;
                border: 0;
                border-radius: 4px;
                background: #2f6f9f;
                color: #fff;
                font-weight: 700;
                cursor: pointer;
              }
              button:hover { background: #24577c; }
              .message {
                min-height: 20px;
                margin-top: 10px;
                color: #697586;
              }
            </style>
          </head>
          <body>
            <div class="field">
              <label for="division">기본 구분</label>
              <select id="division">
                <option value="지하철">지하철</option>
                <option value="공공시설건물">공공시설건물</option>
              </select>
            </div>
            <div class="field">
              <label>층 목록</label>
              <div class="counts">
                <div>
                  <label for="groundCount">지상층</label>
                  <input id="groundCount" type="number" min="0" max="99" step="1">
                </div>
                <div>
                  <label for="basementCount">지하층</label>
                  <input id="basementCount" type="number" min="0" max="99" step="1">
                </div>
              </div>
            </div>
            <div class="field">
              <label>층 목록 미리보기</label>
              <div id="floorPreview" class="floor-preview"></div>
            </div>
            <div class="field">
              <label for="floor">기본 층</label>
              <select id="floor"></select>
            </div>
            <div class="actions">
              <button id="save" type="button">Save</button>
            </div>
            <div id="message" class="message"></div>

            <script>
              window.TagApplierSettings = (() => {
                const el = (id) => document.getElementById(id);

                function defaultFloorName(prefix, index) {
                  return prefix + String(index).padStart(2, "0");
                }

                function generatedFloors(groundCount = countValue("groundCount", 1), basementCount = countValue("basementCount", 0)) {
                  const floors = [];
                  for (let i = groundCount; i >= 1; i -= 1) floors.push(defaultFloorName("F", i));
                  for (let i = 1; i <= basementCount; i += 1) floors.push(defaultFloorName("B", i));
                  return floors.length > 0 ? floors : ["F01"];
                }

                function boundedCount(value) {
                  if (value === "") return null;
                  const parsed = Number.parseInt(value, 10);
                  if (Number.isNaN(parsed)) return null;
                  return Math.max(0, Math.min(99, parsed));
                }

                function countValue(id, fallback) {
                  const count = boundedCount(el(id).value);
                  return count === null ? fallback : count;
                }

                function setDefaultFloorOptions(selected) {
                  const select = el("floor");
                  const floors = normalizeFloors(generatedFloors());
                  select.innerHTML = "";
                  floors.forEach((floor) => {
                    const option = document.createElement("option");
                    option.value = floor;
                    option.textContent = floor;
                    option.selected = floor === selected;
                    select.appendChild(option);
                  });
                  if (!floors.includes(select.value)) select.value = floors[0] || "F01";
                }

                function renderFloorInputs(floors, selectedFloor) {
                  el("floorPreview").textContent = floors.join(", ");
                  setDefaultFloorOptions(selectedFloor);
                }

                function normalizeFloors(floors) {
                  const seen = {};
                  return floors.map((floor) => String(floor).trim()).filter((floor) => {
                    if (!floor || seen[floor]) return false;
                    seen[floor] = true;
                    return true;
                  });
                }

                function rebuildFloors() {
                  renderFloorInputs(generatedFloors(), el("floor").value);
                }

                function init(payload) {
                  el("division").value = payload.division || "지하철";
                  el("groundCount").value = payload.ground_count || 1;
                  el("basementCount").value = payload.basement_count || 0;
                  const floors = generatedFloors();
                  renderFloorInputs(floors, payload.floor || floors[0] || "F01");
                }

                function readPayload() {
                  const groundCount = countValue("groundCount", 1);
                  const basementCount = countValue("basementCount", 0);
                  const floors = normalizeFloors(generatedFloors(groundCount, basementCount));
                  setDefaultFloorOptions(el("floor").value);
                  return {
                    division: el("division").value,
                    floor: floors.includes(el("floor").value) ? el("floor").value : floors[0],
                    ground_count: groundCount,
                    basement_count: basementCount
                  };
                }

                function saveResult(result) {
                  if (!result.ok) {
                    el("message").textContent = result.message || "저장 실패";
                    return;
                  }

                  const floors = result.payload && result.payload.floors ? result.payload.floors : [];
                  el("message").textContent = floors.length > 0 ? "저장 완료: " + floors.join(", ") : "저장 완료";
                }

                document.addEventListener("DOMContentLoaded", () => {
                  el("groundCount").addEventListener("input", rebuildFloors);
                  el("groundCount").addEventListener("change", rebuildFloors);
                  el("basementCount").addEventListener("input", rebuildFloors);
                  el("basementCount").addEventListener("change", rebuildFloors);
                  el("save").addEventListener("click", () => {
                    const payload = readPayload();
                    if (payload.ground_count === 0 && payload.basement_count === 0) {
                      el("message").textContent = "지상층과 지하층 수가 모두 0일 수 없습니다.";
                      return;
                    }
                    if (window.sketchup) window.sketchup.saveSettings(JSON.stringify(payload));
                  });
                  if (window.sketchup) window.sketchup.ready();
                });

                return { init, saveResult };
              })();
            </script>
          </body>
          </html>
        HTML
      end
    end
  end
end
