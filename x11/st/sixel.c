/* Minimal DEC SIXEL decoder for st (fastfetch photo logo support). */
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

struct sixel_image {
	int width, height;
	uint32_t *pixels; /* 0 transparent, else 0xRRGGBB */
};

static void
putpix(struct sixel_image *im, int x, int y, uint32_t c)
{
	int nw, nh, i;
	uint32_t *np;

	if (x < 0 || y < 0 || x >= 4096 || y >= 4096)
		return;
	if (x >= im->width || y >= im->height) {
		nw = x + 1 > im->width ? x + 1 : im->width;
		nh = y + 1 > im->height ? y + 1 : im->height;
		np = calloc((size_t)nw * nh, sizeof(*np));
		if (!np)
			return;
		for (i = 0; i < im->height; i++)
			memcpy(np + (size_t)i * nw, im->pixels + (size_t)i * im->width,
			       im->width * sizeof(*np));
		free(im->pixels);
		im->pixels = np;
		im->width = nw;
		im->height = nh;
	}
	im->pixels[(size_t)y * im->width + x] = c;
}

int
sixel_decode(const char *s, size_t len, unsigned char **out, int *ow, int *oh)
{
	struct sixel_image im = {0};
	uint32_t pal[256] = {0};
	int ncolors = 0;
	int x = 0, y = 0, color = 0;
	int repl = 1;
	int raster_w = 0, raster_h = 0;
	size_t i;
	unsigned char *rgb;
	int w, h, j, k;

	for (i = 0; i < len; i++) {
		unsigned char c = (unsigned char)s[i];
		if (c == '#') {
			int p[5] = {0}, np = 0;
			while (i + 1 < len && np < 5 &&
			       (s[i+1] >= '0' && s[i+1] <= '9' || s[i+1] == ';')) {
				i++;
				if (s[i] == ';') { np++; continue; }
				p[np] = p[np] * 10 + (s[i] - '0');
			}
			if (np >= 4) {
				if (p[0] >= 0 && p[0] < 256) {
					pal[p[0]] = ((uint32_t)(p[2] * 255 / 100) << 16) |
					            ((uint32_t)(p[3] * 255 / 100) << 8) |
					            (uint32_t)(p[4] * 255 / 100);
					if (p[0] + 1 > ncolors)
						ncolors = p[0] + 1;
				}
			} else if (np == 0) {
				color = p[0];
			}
			repl = 1;
			continue;
		}
		if (c == '!') {
			int n = 0;
			while (i + 1 < len && s[i+1] >= '0' && s[i+1] <= '9') {
				i++;
				n = n * 10 + (s[i] - '0');
			}
			repl = n > 0 ? n : 1;
			continue;
		}
		if (c == '"') {
			/* raster attributes: Pan;Pad;Ph;Pv */
			int rp[4] = {0}, rn = 0;
			while (i + 1 < len && rn < 4 &&
			       (s[i+1] >= '0' && s[i+1] <= '9' || s[i+1] == ';')) {
				i++;
				if (s[i] == ';') { rn++; continue; }
				rp[rn] = rp[rn] * 10 + (s[i] - '0');
			}
			if (rn >= 3) {
				raster_w = rp[2];
				raster_h = rp[3];
			}
			repl = 1;
			continue;
		}
		if (c == '$') { x = 0; repl = 1; continue; }
		if (c == '-') { x = 0; y += 6; repl = 1; continue; }
		if (c >= '?' && c <= '~') {
			int bits = c - '?';
			for (j = 0; j < repl; j++) {
				for (k = 0; k < 6; k++) {
					if (bits & (1 << k))
						putpix(&im, x, y + k, color < 256 ? pal[color] : 0);
				}
				x++;
			}
			repl = 1;
			continue;
		}
		repl = 1;
	}

	if (!im.width || !im.height) {
		free(im.pixels);
		return 0;
	}
	/* Sixel data is padded to whole 6-pixel bands; the raster attributes
	 * carry the real image dimensions, so clip to them when present. */
	w = (raster_w > 0 && raster_w < im.width) ? raster_w : im.width;
	h = (raster_h > 0 && raster_h < im.height) ? raster_h : im.height;
	rgb = malloc((size_t)w * h * 4);
	if (!rgb) {
		free(im.pixels);
		return 0;
	}
	for (y = 0; y < h; y++) {
		for (x = 0; x < w; x++) {
			uint32_t c = im.pixels[(size_t)y * im.width + x];
			size_t o = ((size_t)y * w + x) * 4;
			rgb[o+0] = (c >> 16) & 0xff;
			rgb[o+1] = (c >> 8) & 0xff;
			rgb[o+2] = c & 0xff;
			rgb[o+3] = c ? 255 : 0;
		}
	}
	free(im.pixels);
	*out = rgb;
	*ow = w;
	*oh = h;
	return 1;
}
