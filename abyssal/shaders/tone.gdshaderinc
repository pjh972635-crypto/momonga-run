// 웹의 호환 렌더러는 색을 sRGB로 주고받고, 다른 렌더러는 선형으로 주고받는다.
// 셰이더 안에서는 늘 선형으로 셈한다: 받은 색은 take를, 내보낼 색은 give를 거친다. PC와 휴대폰 앱에서는 아무 일도 하지 않는다.
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
vec3 take(vec3 c) { return pow(max(c, vec3(0.0)), vec3(2.2)); }
vec3 give(vec3 c) { return pow(max(c, vec3(0.0)), vec3(0.4545)); }
#else
vec3 take(vec3 c) { return c; }
vec3 give(vec3 c) { return c; }
#endif
