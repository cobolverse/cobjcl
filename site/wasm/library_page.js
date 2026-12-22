/* SPDX-License-Identifier: MIT
 * What the C library asks of a host that a page doesn't have. Module.system
 * is host.mjs's. The dl* pair: libcob looks for CALLed programs with dlopen()
 * before it believes that they are linked in, and a page has none to find. */
mergeInto(LibraryManager.library, {
  _emscripten_system__deps: ['$UTF8ToString'],
  _emscripten_system: function (command) {
    if (!command) return 1;
    return Module['system'] ? Module['system'](UTF8ToString(command)) : 127 * 256;
  },
  _dlopen_js: function () { return 0; },
  _dlsym_js: function () { return 0; },
});
