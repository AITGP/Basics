// ======================================================
// 🔐 Protección APEX - VERSIÓN FINAL OPTIMIZADA
// Autor: Francisco (mejorado con recomendaciones GPT-5)
// ======================================================
(function() {
    'use strict';

    const config = {
        showWarnings: true,
        blockRightClick: true,
        blockKeyShortcuts: true,
        blockDevTools: true,
        blockConsole: false,
        useDebuggerProtection: true,
        redirectOnDevTools: false,
        redirectPageId: 9999,
        aggressiveMode: true // Modo más estricto (controla intervalos)
    };

    // ===== UTILIDAD: Mostrar advertencias =====
    function showApexWarning(message, persistent = false) {
        if (window.apex && apex.message) {
            apex.message.clearErrors();
            apex.message.showErrors([{
                type: "error",
                location: "page",
                message: message,
                unsafe: false
            }]);
            if (!persistent) {
                setTimeout(() => apex.message.clearErrors(), 3000);
            }
        } else {
            alert(message); // fallback si APEX aún no cargó
        }
    }

    // ===== BLOQUEAR CLIC DERECHO =====
    if (config.blockRightClick) {
        document.addEventListener('contextmenu', e => {
            e.preventDefault();
            if (config.showWarnings) showApexWarning('🔒 Clic derecho deshabilitado');
        }, true);
    }

    // ===== BLOQUEAR ATAJOS DE TECLADO =====
    if (config.blockKeyShortcuts) {
        const blockedKeys = [
            { key: 'F12' }, { key: 'F11' },
            { key: 'I', ctrl: true, shift: true },
            { key: 'J', ctrl: true, shift: true },
            { key: 'C', ctrl: true, shift: true }, // nuevo: inspeccionar elemento
            { key: 'U', ctrl: true },
            { key: 'S', ctrl: true },
            { key: 'P', ctrl: true, shift: true },
            { key: 'K', ctrl: true, shift: true },
            { key: 'E', ctrl: true, shift: true }
        ];

        ['keydown', 'keyup', 'keypress'].forEach(eventType => {
            document.addEventListener(eventType, e => {
                // Evita interferir mientras se escribe en inputs
                if (['INPUT', 'TEXTAREA'].includes(document.activeElement.tagName)) return;

                const blocked = blockedKeys.some(combo => {
                    const keyMatch = e.key.toLowerCase() === combo.key.toLowerCase();
                    const ctrlMatch = combo.ctrl ? (e.ctrlKey || e.metaKey) : true;
                    const shiftMatch = combo.shift ? e.shiftKey : true;
                    return keyMatch && ctrlMatch && shiftMatch;
                });

                if (blocked) {
                    e.preventDefault();
                    e.stopPropagation();
                    e.stopImmediatePropagation();
                    if (config.showWarnings && eventType === 'keydown')
                        showApexWarning('⚠️ Acceso denegado: combinación bloqueada');
                }
            }, true);
        });
    }

    // ===== MODO AGRESIVO =====
    if (config.aggressiveMode) {
        // Interceptar view-source:
        const originalOpen = window.open;
        window.open = function(url, ...args) {
            if (url && url.toString().includes('view-source:')) {
                showApexWarning('🚫 Acceso denegado al código fuente');
                return null;
            }
            return originalOpen.call(window, url, ...args);
        };

        // Prevenir arrastrar y selección
        ['dragstart', 'selectstart'].forEach(ev =>
            document.addEventListener(ev, e => e.preventDefault(), true)
        );
    }

    // ===== DETECTAR DEVTOOLS =====
    if (config.blockDevTools) {
        let devtoolsOpen = false;

        const handleDevToolsOpen = () => {
            if (config.showWarnings) showApexWarning('🚨 DevTools detectado', true);
            if (config.redirectOnDevTools) {
                setTimeout(() => {
                    apex.navigation.redirect(
                        apex.util.makeApplicationUrl({
                            appId: apex.env.APP_ID,
                            pageId: config.redirectPageId
                        })
                    );
                }, 1500);
            } else {
                document.querySelectorAll('.sensitive-data, .protected-content').forEach(el => {
                    el.style.filter = 'blur(20px)';
                    el.style.transition = 'filter 0.3s ease';
                    setTimeout(() => el.style.display = 'none', 400);
                });
            }
        };

        const detectDevToolsBySize = () => {
            const threshold = 160;
            const width = window.outerWidth - window.innerWidth > threshold;
            const height = window.outerHeight - window.innerHeight > threshold;
            if ((width || height) && !devtoolsOpen) {
                devtoolsOpen = true;
                handleDevToolsOpen();
            } else if (!width && !height) {
                devtoolsOpen = false;
            }
        };

        const checkDebugger = () => {
            const start = performance.now();
            debugger;
            const end = performance.now();
            if (end - start > 100) handleDevToolsOpen();
        };

        const consoleDetector = () => {
            let counter = 0;
            const el = new Image();
            Object.defineProperty(el, 'id', {
                get: function() {
                    counter++;
                    if (counter > 2) handleDevToolsOpen();
                    return 'console-detector';
                }
            });
            console.dir(el);
        };

        if (config.aggressiveMode) {
            setInterval(detectDevToolsBySize, 1500);
            if (config.useDebuggerProtection) setInterval(checkDebugger, 5000);
            setInterval(consoleDetector, 3000);
        }
    }

    // ===== BLOQUEAR CONSOLE (opcional) =====
    if (config.blockConsole) {
        ['log', 'warn', 'error', 'info', 'debug', 'trace', 'dir', 'dirxml'].forEach(m => {
            console[m] = function() {};
        });
    }

    // ===== DETECCIÓN EXTRA =====
    Object.defineProperty(window, 'devtools', {
        get: function() { handleDevToolsOpen(); return false; },
        set: function() { handleDevToolsOpen(); }
    });

    // ===== ANTI PAUSA DE SCRIPT (anti-pretty-print) =====
    if (config.useDebuggerProtection && config.aggressiveMode) {
        (function antiDebugLoop() {
            setInterval(() => {
                const t = Date.now();
                debugger;
                if (Date.now() - t > 100) handleDevToolsOpen();
            }, 4000);
        })();
    }

    // ===== MENSAJES EN CONSOLA =====
    console.log('%c🔒 ACCESO RESTRINGIDO', 'color:red;font-size:32px;font-weight:bold;');
    console.log('%c⚠️ ADVERTENCIA: No pegues código aquí', 'color:orange;font-size:18px;');
    console.log('%cEsto es solo para desarrolladores.\nCopiar/pegar código aquí puede comprometer tu seguridad.\nMás info: https://es.wikipedia.org/wiki/Self-XSS', 'font-size:13px;');

    if (location.hostname.includes('localhost') || location.hostname.includes('dev')) {
        console.log('%c[DEV] Protección APEX activa', 'color:green;', config);
    }

})();
