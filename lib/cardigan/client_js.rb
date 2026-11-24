# typed: strict
# frozen_string_literal: true

module Cardigan
  module ClientJS
    SOURCE = <<~JS
      (() => {
        function resolveNode(root, path) {
          let node = root;
          for (const idx of path) {
            if (!node || !node.childNodes) return null;
            node = node.childNodes[idx];
          }
          return node;
        }

        function htmlToNode(html) {
          const tpl = document.createElement("template");
          tpl.innerHTML = html;
          return tpl.content.firstChild;
        }

        function setAttr(el, name, value) {
          if (name === "value" && "value" in el) {
            if (el.value !== String(value)) el.value = String(value);
          } else if (name === "checked" && "checked" in el) {
            el.checked = Boolean(value);
          } else if (name === "disabled" && "disabled" in el) {
            el.disabled = Boolean(value);
          }

          if (value === true) {
            el.setAttribute(name, "");
          } else if (value === false || value === null) {
            el.removeAttribute(name);
          } else {
            el.setAttribute(name, String(value));
          }
        }

        function applyPatches(root, patches) {
          for (const patch of patches) {
            const target = resolveNode(root, patch.path);
            if (!target) continue;

            switch (patch.op) {
              case "set_text":
                target.nodeValue = patch.text;
                break;
              case "set_attr":
                setAttr(target, patch.name, patch.value);
                break;
              case "remove_attr":
                if (patch.name === "disabled" && "disabled" in target) target.disabled = false;
                if (patch.name === "checked" && "checked" in target) target.checked = false;
                target.removeAttribute(patch.name);
                break;
              case "replace": {
                const next = htmlToNode(patch.html);
                if (next && target.parentNode) target.parentNode.replaceChild(next, target);
                break;
              }
              case "insert_child": {
                const child = htmlToNode(patch.html);
                if (!child) break;
                const ref = target.childNodes[patch.index] || null;
                target.insertBefore(child, ref);
                break;
              }
              case "remove_child": {
                const child = target.childNodes[patch.index];
                if (child) target.removeChild(child);
                break;
              }
              case "move_child": {
                const child = target.childNodes[patch.from];
                if (!child) break;
                target.removeChild(child);
                const ref = target.childNodes[patch.to] || null;
                target.insertBefore(child, ref);
                break;
              }
            }
          }
        }

        function injectCSS(css) {
          if (!css || !document.head) return;
          if (document.head.querySelector('link[href="/_cardigan/styles.css"]')) return;
          let styleEl = document.head.querySelector("style[data-cardigan-styles]");
          if (!styleEl) {
            styleEl = document.createElement("style");
            styleEl.setAttribute("data-cardigan-styles", "");
            document.head.appendChild(styleEl);
          }
          styleEl.textContent = styleEl.textContent ? `${styleEl.textContent}\n${css}` : css;
        }

        async function sendEvent(island, eventType, eventId, target) {
          const sessionId = island.getAttribute("data-cardigan-island");
          const payload = {
            session_id: sessionId,
            event_id: eventId,
            type: eventType,
            value: "value" in target ? String(target.value) : "",
            checked: "checked" in target ? Boolean(target.checked) : false
          };

          const res = await fetch("/_cardigan/event", {
            method: "POST",
            headers: {
              "Content-Type": "application/json",
              "X-Cardigan-Event": "1"
            },
            body: JSON.stringify(payload)
          });
          if (res.status === 410) {
            const ev = new CustomEvent("cardigan:expired", {
              detail: { sessionId, island },
              cancelable: true
            });
            if (window.dispatchEvent(ev)) window.location.reload();
            return;
          }
          if (!res.ok) return;

          const data = await res.json();
          if (data.css) injectCSS(data.css);
          if (Array.isArray(data.patches)) {
            applyPatches(island, data.patches);
            window.dispatchEvent(new CustomEvent("cardigan:patches", { detail: data.patches }));
          }
        }

        for (const eventType of ["click", "input", "change", "submit"]) {
          document.addEventListener(eventType, (e) => {
            const attr = `data-cardigan-on-${eventType}`;
            const target = e.target && e.target.closest ? e.target.closest(`[${attr}]`) : null;
            if (!target) return;
            const island = target.closest("[data-cardigan-island]");
            if (!island) return;
            if (eventType === "submit") e.preventDefault();
            sendEvent(island, eventType, target.getAttribute(attr), target);
          });
        }

        function connectStreams() {
          const streamIslands = document.querySelectorAll("[data-cardigan-stream]");
          for (const island of streamIslands) {
            const sessionId = island.getAttribute("data-cardigan-island");
            if (!sessionId) continue;
            const url = island.getAttribute("data-cardigan-stream") || `/_cardigan/stream?session_id=${encodeURIComponent(sessionId)}`;
            const source = new EventSource(url);
            source.addEventListener("patches", (e) => {
              const data = JSON.parse(e.data);
              if (data.css) injectCSS(data.css);
              if (Array.isArray(data.patches)) {
                applyPatches(island, data.patches);
                window.dispatchEvent(new CustomEvent("cardigan:patches", { detail: data.patches }));
              }
            });
            source.addEventListener("done", () => source.close());
          }
        }

        if (document.readyState === "loading") {
          document.addEventListener("DOMContentLoaded", connectStreams);
        } else {
          connectStreams();
        }
      })();
    JS
  end
end
