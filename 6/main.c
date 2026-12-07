#include <c64.h>
#include <stdint.h>
#include <string.h>

#define SCREEN  ((volatile uint8_t *)0x0400)
#define COLOR   ((volatile uint8_t *)0xd800)

#define MAXN    2048            /* light ids are below this */
#define NONE    0xff            /* distance of a light not reached yet */

#define ROWS    12              /* rows of lights on screen, below the top row */

#define WIREH   0x40            /* horizontal line */
#define WIREV   0x5d            /* vertical line */

/* The kernal is switched out, and the ram below it holds these two */
#define queue   ((uint16_t *)0xe000)    /* lights in the order they were reached */
#define grid    ((uint16_t *)0xf000)    /* light at each place, row by row */
#define ROOM    ((0xfffa - 0xf000) / 2) /* lights there is room for, below the vectors */

/* Part two, where lights 1, 2 and 3 go, and the light to look for */
static const uint8_t pins[3][2] = {{47, 30}, {29, 59}, {56, 35}};
#define WANTED  2026

/* Puzzle input, each line as a light and those it is connected to, then 0 */
static const uint16_t input[] = {
#include "input.h"
    0,
};

/* All of these are indexed by the id of the light */
static uint16_t adj[MAXN][4];   /* lights it is connected to */
static uint8_t deg[MAXN];       /* and how many they are, 0 if no such light */
static uint8_t dist[MAXN];      /* steps from the corner we start in */
static uint8_t px[MAXN];        /* place in the grid */
static uint8_t py[MAXN];

static uint16_t lights;         /* number of lights */
static uint8_t width;           /* size of the grid */
static uint8_t height;

/* Something is wrong with the input, red border */
static void fail(void)
{
    VIC.bordercolor = 2;
    for (;;)
        ;
}

/* Write a number on screen, return the number of digits */
static uint8_t number(volatile uint8_t *p, uint16_t n, uint8_t color)
{
    static const uint16_t tens[] = {10000, 1000, 100, 10, 1};
    uint8_t len = 0;

    for (uint8_t i = 0; i < 5; i++) {
        uint8_t digit = '0';
        while (n >= tens[i]) {
            n -= tens[i];
            digit++;
        }
        if (digit != '0' || len != 0 || i == 4) {
            p[len] = digit;
            p[len + (COLOR - SCREEN)] = color;
            len++;
        }
    }
    return len;
}

/* Add b to the lights that a is connected to */
static void connect(uint16_t a, uint16_t b)
{
    for (uint8_t i = 0; i < deg[a]; i++)
        if (adj[a][i] == b)
            return;             /* already there */

    if (deg[a] == 4)
        fail();
    if (deg[a] == 0 && ++lights > ROOM)
        fail();
    adj[a][deg[a]++] = b;
}

/* Read the manual */
static void parse(void)
{
    const uint16_t *p = input;

    while (*p != 0) {
        uint16_t from = *p++;

        for (; *p != 0; p++) {
            if (from >= MAXN || *p >= MAXN)
                fail();
            connect(from, *p);
            connect(*p, from);
        }
        p++;
    }
}

/* Give the light a place in the grid, knowing the places of those before it */
static void locate(uint16_t light)
{
    static uint8_t second;      /* set when the corner has one light placed */
    uint8_t parents = 0;
    uint8_t x = 0;
    uint8_t y = 0;

    for (uint8_t i = 0; i < deg[light]; i++) {
        uint16_t other = adj[light][i];
        if (dist[other] != (uint8_t)(dist[light] - 1))
            continue;
        parents++;
        if (px[other] > x)
            x = px[other];
        if (py[other] > y)
            y = py[other];
    }

    if (parents == 1) {         /* along the top or the left side */
        if (x == 0 && y == 0) { /* next to the corner, pick a side */
            if (second)
                y = 1;
            else
                x = 1;
            second = 1;
        } else if (y == 0) {
            x++;
        } else {
            y++;
        }
    }

    px[light] = x;
    py[light] = y;
    if (x >= width)
        width = x + 1;
    if (y >= height)
        height = y + 1;
}

/* Walk the wires from a corner, and find the place of every light */
static void untangle(void)
{
    uint16_t corner = 0;
    uint8_t least = NONE;
    uint16_t head = 0;
    uint16_t tail = 0;

    for (uint16_t i = 0; i < MAXN; i++)         /* corners have the fewest wires */
        if (deg[i] != 0 && deg[i] < least) {
            least = deg[i];
            corner = i;
        }

    memset(dist, NONE, sizeof dist);
    dist[corner] = 0;
    queue[tail++] = corner;
    width = 1;
    height = 1;

    while (head != tail) {
        uint16_t light = queue[head++];

        if (dist[light] != 0)
            locate(light);

        for (uint8_t i = 0; i < deg[light]; i++) {
            uint16_t other = adj[light][i];
            if (dist[other] == NONE) {
                dist[other] = dist[light] + 1;
                queue[tail++] = other;
            }
        }
    }

    if (tail != lights)         /* some lights are not connected */
        fail();
}

/* Flip and turn the grid until lights 1, 2 and 3 are the right way from each other */
static uint8_t orient(void)
{
    for (uint8_t turn = 0; turn < 8; turn++) {
        if (px[2] - px[1] == pins[1][0] - pins[0][0] &&
            py[2] - py[1] == pins[1][1] - pins[0][1] &&
            px[3] - px[1] == pins[2][0] - pins[0][0] &&
            py[3] - py[1] == pins[2][1] - pins[0][1])
            return 1;

        /* flip left to right every time, top to bottom every other time,
           and around the diagonal every fourth, that makes all eight ways */
        uint8_t diagonal = (turn & 3) == 3;

        for (uint16_t i = 0; i < MAXN; i++) {
            uint8_t x = width - 1 - px[i];
            uint8_t y = turn & 1 ? height - 1 - py[i] : py[i];
            px[i] = diagonal ? y : x;
            py[i] = diagonal ? x : y;
        }
        if (diagonal) {
            uint8_t t = width;
            width = height;
            height = t;
        }
    }
    return 0;                   /* no way, and the grid is back as it was */
}

/* Note who is where */
static void place(void)
{
    for (uint16_t i = 0; i < MAXN; i++)
        if (deg[i] != 0)
            grid[py[i] * width + px[i]] = i;
}

/* Write text on screen, return the number of characters */
static uint8_t print(volatile uint8_t *p, const char *s)
{
    uint8_t len = 0;

    for (; s[len] != 0; len++) {
        p[len] = s[len] & 0x3f; /* screen code */
        p[len + (COLOR - SCREEN)] = 15;
    }
    return len;
}

/* Show the part of the grid that has the light at x, y in the top left */
static void draw(uint8_t x, uint8_t y, uint8_t cell, uint16_t mid)
{
    volatile uint8_t *p = SCREEN + 40;

    for (uint8_t row = y; row != (uint8_t)(y + ROWS); row++) {
        uint16_t *line = grid + row * width;
        uint8_t col = x;
        uint8_t n;

        for (uint8_t i = 0; i < 40; i += n, col++) {
            n = 0;
            if (row < height && col < width) {
                uint16_t light = line[col];
                n = number(p + i, light, light == mid ? 1 : 15);
            }

            /* wires to the light on the right, and to the one below */
            uint8_t right = row < height && col + 1 < width ? WIREH : ' ';
            uint8_t below = row + 1 < height && col < width ? WIREV : ' ';

            for (; n < cell && i + n < 40; n++) {
                p[i + n] = right;
                p[i + n + (COLOR - SCREEN)] = 11;
            }
            for (n = 0; n < cell && i + n < 40; n++) {
                p[40 + i + n] = n == 0 ? below : ' ';
                p[40 + i + n + (COLOR - SCREEN)] = 11;
            }
        }
        p += 80;
    }
}

/* Keys held down in the given rows of the keyboard, one bit for each column */
static uint8_t keyboard(uint8_t rows)
{
    CIA1.pra = ~rows;
    return ~CIA1.prb;
}

/* Show the grid around the light in the middle, cursor keys move around */
static void view(uint8_t oriented)
{
    uint8_t mx = (width - 1) / 2;
    uint8_t my = (height - 1) / 2;
    uint16_t mid = grid[my * width + mx];

    uint16_t most = MAXN - 1;   /* widest id decides the size of a cell */
    while (deg[most] == 0)
        most--;
    uint8_t cell = number(SCREEN, most, 0) + 2;

    volatile uint8_t *p = SCREEN;

    p += print(p, "MIDDLE ");
    p += number(p, mid, 1) + 3;

    if (oriented && deg[WANTED] != 0) {         /* count from where light 1 is */
        p += number(p, WANTED, 15);
        p += print(p, " AT ");
        p += number(p, pins[0][0] - px[1] + px[WANTED], 1);
        p += print(p, ",");
        number(p, pins[0][1] - py[1] + py[WANTED], 1);
    }

    /* how far the view can go */
    uint8_t cols = 40 / cell;
    uint8_t maxx = width > cols ? width - cols : 0;
    uint8_t maxy = height > ROWS ? height - ROWS : 0;

    uint8_t x = mx > cols / 2 ? mx - cols / 2 : 0;
    uint8_t y = my > ROWS / 2 ? my - ROWS / 2 : 0;
    if (x > maxx)
        x = maxx;
    if (y > maxy)
        y = maxy;

    for (;;) {
        draw(x, y, cell, mid);

        for (;;) {              /* wait for a cursor key that leads somewhere */
            uint8_t keys = keyboard(0x01);
            uint8_t shift = (keyboard(0x02) & 0x80) | (keyboard(0x40) & 0x10);
            uint8_t oldx = x;
            uint8_t oldy = y;

            if (keys & 0x80) {  /* up and down */
                if (shift && y != 0)
                    y--;
                else if (!shift && y != maxy)
                    y++;
            }
            if (keys & 0x04) {  /* left and right */
                if (shift && x != 0)
                    x--;
                else if (!shift && x != maxx)
                    x++;
            }
            if (x != oldx || y != oldy)
                break;
        }
    }
}

/* Something to point the interrupt vectors at */
__attribute__((interrupt)) static void nothing(void)
{
}

int main(void)
{
    __asm__("sei");             /* kick the kernal out, all ram but i/o */
    *(volatile uint8_t *)0x01 = 0x35;
    *(void (**)(void))0xfffa = nothing;         /* restore key */
    *(void (**)(void))0xfffe = nothing;

    VIC.bordercolor = 0;        /* black border and background */
    VIC.bgcolor0 = 0;
    VIC.addr = 0x15;            /* upper case, the c library starts in lower */

    for (uint16_t i = 0; i < 1000; i++)         /* clear screen */
        SCREEN[i] = ' ';

    parse();
    untangle();
    uint8_t oriented = orient();
    place();
    view(oriented);
}
