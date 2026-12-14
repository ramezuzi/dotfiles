/* See LICENSE file for copyright and license details.
 *
 * DWM port of the Umbriel + Noctalia desktop.
 * Flat black, zero borders/gaps, numbered workspaces, scratchpads and the
 * same Super-key bindings as ~/.config/umbriel/modules/keybinds.toml.
 */

#include <X11/XF86keysym.h>

/* Patch helpers: movestack.c and fibonacci.c are included by their patches. */
#include "movestack.c"
#include "fibonacci.c"

#define SCRATCHPAD_MASK (1u << LENGTH(tags))

/* appearance */
static const unsigned int borderpx  = 0;        /* no window borders */
static const unsigned int snap      = 8;        /* snap pixel */
static const int showbar            = 1;        /* reserves 28px for Polybar */
static const int topbar             = 1;        /* bar at the top */
static const int barheight          = 28;       /* matches the Noctalia bar */
static const char *fonts[]          = { "JetBrainsMonoNL Nerd Font Mono:style=Bold:size=10" };
static const char dmenufont[]       = "JetBrainsMonoNL Nerd Font Mono:style=Bold:size=10";
static const char col_black[]       = "#000000";
static const char col_text[]        = "#c8c8c8";
static const char col_inactive[]    = "#707070";
static const char *colors[][3]      = {
	/*               fg            bg         border   */
	[SchemeNorm] = { col_inactive, col_black, col_black },
	[SchemeSel]  = { col_text,     col_black, col_black },
};

/* tagging: Super+N and Super+Shift+N match Umbriel's --create behavior. */
static const char *tags[] = { "1", "2", "3", "4", "5", "6", "7", "8", "9" };

static const Rule rules[] = {
	/* xprop(1): WM_CLASS(STRING) = instance, class; WM_NAME(STRING) = title */
	/* class     instance  title                tags mask  isfloating  monitor */
	{ NULL,      NULL,     "Picture-in-Picture", 0,        1,          -1 },
	{ NULL,      NULL,     "Picture in picture", 0,        1,          -1 },
};

/* layout(s): full-width monocle is closest to Umbriel scrolling extent 1.0. */
static const float mfact     = 0.50;
static const int nmaster     = 1;
static const int resizehints = 0;
static const int lockfullscreen = 1;
static const int refreshrate = 120;

static const Layout layouts[] = {
	/* symbol     arrange function */
	{ "[M]",      monocle },  /* default: one full-width column at a time */
	{ "[]=",      tile },
	{ "><>",      NULL },     /* floating */
	{ "[@]",      spiral },
	{ "D|",       dwindle },
};

/* key definitions */
#define MODKEY Mod4Mask
#define TAGKEYS(KEY,TAG) \
	{ MODKEY,                       KEY,      view,           {.ui = 1 << TAG} }, \
	{ MODKEY|ControlMask,           KEY,      toggleview,     {.ui = 1 << TAG} }, \
	{ MODKEY|ShiftMask,             KEY,      tag,            {.ui = 1 << TAG} }, \
	{ MODKEY|ControlMask|ShiftMask, KEY,      toggletag,      {.ui = 1 << TAG} },

#define SHCMD(cmd) { .v = (const char*[]){ "/bin/sh", "-c", cmd, NULL } }

/* dwm's spawn() special-cases dmenucmd, so keep a valid definition. */
static char dmenumon[8];
static const char *dmenucmd[] = { "rofi", "-show", "drun", NULL };
static const char *termcmd[]     = { "kitty", NULL };
static const char *stcmd[]       = { "st", NULL };
static const char *xtermcmd[]    = { "xterm", NULL };
static const char *filecmd[]     = { "nautilus", NULL };
static const char *launchercmd[] = { "rofi", "-show", "drun", NULL };
static const char *windowcmd[]   = { "rofi", "-show", "window", NULL };

/* Toggle true fullscreen. */
static void
togglefullscr(const Arg *arg)
{
	if (selmon->sel)
		setfullscreen(selmon->sel, !selmon->sel->isfullscreen);
}

/* Maximize to the work area, retaining the previous floating/tiled state. */
static void
togglemaximize(const Arg *arg)
{
	Client *c = selmon->sel;

	if (!c || c->isfixed || c->isfullscreen)
		return;
	if (!c->ismax) {
		c->maxwasfloating = c->isfloating;
		c->oldx = c->x;
		c->oldy = c->y;
		c->oldw = c->w;
		c->oldh = c->h;
		c->isfloating = 1;
		c->ismax = 1;
		resize(c, selmon->wx, selmon->wy, selmon->ww, selmon->wh, 0);
	} else {
		c->ismax = 0;
		c->isfloating = c->maxwasfloating;
		resize(c, c->oldx, c->oldy, c->oldw, c->oldh, 0);
	}
	arrange(selmon);
}

/* Pin/unpin a window on every numbered workspace. */
static void
togglesticky(const Arg *arg)
{
	Client *c = selmon->sel;

	if (!c)
		return;
	c->tags = c->tags == TAGMASK ? selmon->tagset[selmon->seltags] : TAGMASK;
	focus(NULL);
	arrange(selmon);
}

/* Restore the first scratchpad with the Key function signature. */
static void
scratchpad_restore(const Arg *arg)
{
	scratchpad_show_first();
}

/* Umbriel's extent presets: 0.333, 0.5, 0.667. */
static void
cyclemfact(const Arg *arg)
{
	static const float presets[] = { 0.333, 0.5, 0.667 };
	static int current = 1;

	current = (current + arg->i + LENGTH(presets)) % LENGTH(presets);
	selmon->mfact = presets[current];
	arrange(selmon);
}

static const Key keys[] = {
	/* modifier                     key        function        argument */

	/* Applications and session */
	{ MODKEY,                       XK_b,      spawn,          {.v = filecmd } },
	{ MODKEY,                       XK_Return, spawn,          {.v = termcmd } },
	{ MODKEY|ShiftMask,             XK_Return, spawn,          {.v = stcmd } },
	{ MODKEY|ControlMask,           XK_Return, spawn,          {.v = xtermcmd } },
	{ MODKEY,                       XK_space,  spawn,          {.v = launchercmd } },
	{ MODKEY,                       XK_q,      killclient,     {0} },
	{ MODKEY,                       XK_Escape, spawn,          SHCMD("$HOME/.config/dwm/scripts/session.sh") },
	{ MODKEY|ShiftMask,             XK_Escape, quit,           {0} },
	{ MODKEY,                       XK_h,      cyclelayout,    {.i = +1 } },

	/* Media, volume and brightness (Dunst supplies the OSDs). */
	{ 0, XF86XK_AudioRaiseVolume,              spawn,          SHCMD("$HOME/.config/dwm/scripts/osd.sh volume-up") },
	{ 0, XF86XK_AudioLowerVolume,              spawn,          SHCMD("$HOME/.config/dwm/scripts/osd.sh volume-down") },
	{ 0, XF86XK_AudioMute,                     spawn,          SHCMD("$HOME/.config/dwm/scripts/osd.sh volume-mute") },
	{ 0, XF86XK_AudioPlay,                     spawn,          SHCMD("playerctl play-pause") },
	{ 0, XF86XK_AudioNext,                     spawn,          SHCMD("playerctl next") },
	{ 0, XF86XK_AudioPrev,                     spawn,          SHCMD("playerctl previous") },
	{ 0, XF86XK_MonBrightnessUp,               spawn,          SHCMD("$HOME/.config/dwm/scripts/osd.sh brightness-up") },
	{ 0, XF86XK_MonBrightnessDown,             spawn,          SHCMD("$HOME/.config/dwm/scripts/osd.sh brightness-down") },

	/* Focus and movement. Arrows and Colemak N/E/I/O are both bound. */
	{ MODKEY,                       XK_Left,   focusstack,     {.i = -1 } },
	{ MODKEY,                       XK_Down,   focusstack,     {.i = +1 } },
	{ MODKEY,                       XK_Up,     focusstack,     {.i = -1 } },
	{ MODKEY,                       XK_Right,  focusstack,     {.i = +1 } },
	{ MODKEY,                       XK_n,      focusstack,     {.i = -1 } },
	{ MODKEY,                       XK_e,      focusstack,     {.i = +1 } },
	{ MODKEY,                       XK_i,      focusstack,     {.i = -1 } },
	{ MODKEY,                       XK_o,      focusstack,     {.i = +1 } },
	{ MODKEY,                       XK_F1,     focusstack,     {.i = +1 } },
	{ MODKEY|ShiftMask,             XK_Left,   movestack,      {.i = -1 } },
	{ MODKEY|ShiftMask,             XK_Down,   movestack,      {.i = +1 } },
	{ MODKEY|ShiftMask,             XK_Up,     movestack,      {.i = -1 } },
	{ MODKEY|ShiftMask,             XK_Right,  movestack,      {.i = +1 } },

	/* Window state and layout */
	{ MODKEY,                       XK_t,      togglefloating, {0} },
	{ MODKEY|ShiftMask,             XK_t,      togglefloating, {0} },
	{ MODKEY,                       XK_p,      togglesticky,   {0} },
	{ MODKEY,                       XK_m,      togglemaximize, {0} },
	{ MODKEY,                       XK_f,      togglefullscr,  {0} },
	{ MODKEY|ControlMask,           XK_f,      togglemaximize, {0} },
	{ MODKEY|Mod1Mask,              XK_f,      togglemaximize, {0} },
	{ MODKEY,                       XK_r,      cyclemfact,     {.i = +1 } },
	{ MODKEY|ShiftMask,             XK_r,      cyclemfact,     {.i = -1 } },
	{ MODKEY,                       XK_minus,  setmfact,       {.f = -0.02 } },
	{ MODKEY,                       XK_equal,  setmfact,       {.f = +0.02 } },
	{ MODKEY|ControlMask,           XK_minus,  setmfact,       {.f = -0.02 } },
	{ MODKEY|ControlMask,           XK_equal,  setmfact,       {.f = +0.02 } },
	{ MODKEY,                       XK_comma,  zoom,           {0} },
	{ MODKEY,                       XK_period, movestack,      {.i = +1 } },
	{ MODKEY|ControlMask,           XK_comma,  movestack,      {.i = -1 } },
	{ MODKEY|ControlMask,           XK_period, movestack,      {.i = +1 } },
	{ MODKEY,                       XK_w,      setlayout,      {0} },
	{ MODKEY|Mod1Mask,              XK_Right,  focusstack,     {.i = +1 } },
	{ MODKEY|Mod1Mask,              XK_Left,   focusstack,     {.i = -1 } },
	{ MODKEY|ShiftMask,             XK_o,      spawn,          {.v = windowcmd } },

	/* Workspaces 1..9 */
	TAGKEYS(                        XK_1,                      0)
	TAGKEYS(                        XK_2,                      1)
	TAGKEYS(                        XK_3,                      2)
	TAGKEYS(                        XK_4,                      3)
	TAGKEYS(                        XK_5,                      4)
	TAGKEYS(                        XK_6,                      5)
	TAGKEYS(                        XK_7,                      6)
	TAGKEYS(                        XK_8,                      7)
	TAGKEYS(                        XK_9,                      8)

	/* Scratchpad */
	{ MODKEY|ShiftMask,             XK_space,  scratchpad_hide,       {0} },
	{ MODKEY,                       XK_c,      scratchpad_show,       {0} },
	{ MODKEY|ControlMask,           XK_space,  scratchpad_restore,    {0} },
	{ MODKEY,                       XK_Tab,    scratchpad_show,       {0} },
};

/* button definitions */
static const Button buttons[] = {
	/* click                event mask      button          function        argument */
	{ ClkLtSymbol,          0,              Button1,        setlayout,      {0} },
	{ ClkLtSymbol,          0,              Button3,        setlayout,      {.v = &layouts[2] } },
	{ ClkWinTitle,          0,              Button2,        zoom,           {0} },
	{ ClkStatusText,        0,              Button2,        spawn,          {.v = termcmd } },
	{ ClkClientWin,         MODKEY,         Button1,        movemouse,      {0} },
	{ ClkClientWin,         MODKEY,         Button2,        togglefloating, {0} },
	{ ClkClientWin,         MODKEY,         Button3,        resizemouse,    {0} },
	{ ClkClientWin,         MODKEY,         Button4,        focusstack,     {.i = -1 } },
	{ ClkClientWin,         MODKEY,         Button5,        focusstack,     {.i = +1 } },
	{ ClkRootWin,           MODKEY,         Button4,        focusstack,     {.i = -1 } },
	{ ClkRootWin,           MODKEY,         Button5,        focusstack,     {.i = +1 } },
	{ ClkTagBar,            0,              Button1,        view,           {0} },
	{ ClkTagBar,            0,              Button3,        toggleview,     {0} },
	{ ClkTagBar,            MODKEY,         Button1,        tag,            {0} },
	{ ClkTagBar,            MODKEY,         Button3,        toggletag,      {0} },
};
