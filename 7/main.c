#define MAXLOCS  4096
#define MAXLINES 4096
#define STACK    (MAXLOCS * 64L)        /* room to go deep */

struct loc {
    const char *name;
    struct loc *parent;                 /* location this one is tied to, itself if none */
    long x, y;                          /* how far from parent, times two so halves fit */
};

struct between {                        /* mid is between a and b */
    struct loc *mid, *a, *b;
};

struct tie {                            /* a is x,y from b, times two */
    struct loc *a, *b;
    long x, y;
};

struct stackswap {                      /* exec stack description */
    void *lower;
    unsigned long upper;
    void *pointer;
};

/* exec.library */
void *OpenLibrary(__reg("a6") void *, __reg("a1") const char *, __reg("d0") long) = "\tjsr\t-552(a6)";
void CloseLibrary(__reg("a6") void *, __reg("a1") void *) = "\tjsr\t-414(a6)";
void StackSwap(__reg("a6") void *, __reg("a0") struct stackswap *) = "\tjsr\t-732(a6)";

/* dos.library */
long Output(__reg("a6") void *) = "\tjsr\t-60(a6)";
long Write(__reg("a6") void *, __reg("d1") long, __reg("d2") const char *, __reg("d3") long) = "\tjsr\t-48(a6)";

extern const char input[];

static struct loc locs[MAXLOCS];        /* locs[0] is 0,0 */
static int count;                       /* number of locations */
static struct between lines[MAXLINES];  /* the between lines */
static int betweens;
static struct tie ties[MAXLOCS];        /* every tie made, in order */
static int tiecount;
static int said;                        /* ties the input says straight out, the rest are worked out */
static const char *p;                   /* read pointer */
static const char *error;               /* message if input is bad */

static char stack[STACK];
static struct stackswap swap;
static void *sys;
static char text[MAXLOCS * 40L];        /* what we print */
static char *end;                       /* end of result so far */

static void read(void);
static struct loc *lookup(void);
static void solve(void);
static void result(const char *name);
static int path(struct loc *l, struct loc *to, struct tie *from);

int start(void)                         /* program entry, must be first */
{
    const char *s;
    void *dos;
    long length = 0;

    sys = *(void **)4;
    swap.lower = stack;
    swap.upper = (unsigned long)(stack + STACK);
    swap.pointer = stack + STACK;
    StackSwap(sys, &swap);              /* switch to the big stack */
    read();
    solve();
    StackSwap(sys, &swap);              /* and back */

    end = text;
    result("SHOVEL");
    result("X");
    p = "X";
    path(locs, lookup(), 0);            /* how we got from X to 0,0 */

    s = error != 0 ? error : text;      /* print result or error */
    while (s[length] != 0)
        length++;
    dos = OpenLibrary(sys, "dos.library", 0);
    Write(dos, Output(dos), s, length);
    CloseLibrary(sys, dos);
    return error != 0 ? 20 : 0;
}

static void skip(const char *word)      /* step past a word we know is there */
{
    while (*word++ != 0)
        p++;
}

static long number(void)                /* read number, with or without sign */
{
    int minus = *p == '-';
    long n = 0;

    if (*p == '-' || *p == '+')
        p++;
    while (*p >= '0' && *p <= '9')
        n = n * 10 + (*p++ - '0');
    return minus ? -n : n;
}

static struct loc *lookup(void)         /* read name, return its location */
{
    struct loc *l;

    for (l = locs; l != locs + count; l++) {
        const char *a = l->name;
        const char *b = p;

        while (*a >= 'A' && *a == *b) { /* compare names */
            a++;
            b++;
        }
        if (*a < 'A' && *b < 'A') {     /* both names ended */
            p = b;
            return l;
        }
    }
    if (count == MAXLOCS) {
        error = "Too many locations\n";
        return locs;                    /* any location will do */
    }
    l->name = p;                        /* not seen before, add it */
    l->parent = l;                      /* tied to nothing yet */
    count++;
    while (*p >= 'A')
        p++;
    return l;
}

/* tied locations hang together through their parents. follow them to the
   last one, and remember how far from that one we are for next time */
static struct loc *root(struct loc *l)
{
    struct loc *last;

    if (l->parent == l)
        return l;
    last = root(l->parent);
    l->x += l->parent->x;
    l->y += l->parent->y;
    l->parent = last;
    return last;
}

static int tied(struct loc *a, struct loc *b)   /* do we know how far a is from b */
{
    return root(a) == root(b);
}

/* a is x,y from b. if that is news, hang everything tied to a onto b */
static int tie(struct loc *a, struct loc *b, long x, long y)
{
    struct loc *last = root(a);

    if (tied(a, b)) {                   /* we knew already, check that it agrees */
        if (a->x - b->x != x || a->y - b->y != y)
            error = "Lines disagree\n";
        return 0;
    }
    last->parent = b->parent;
    last->x = b->x + x - a->x;
    last->y = b->y + y - a->y;
    ties[tiecount].a = a;               /* keep it for the path */
    ties[tiecount].b = b;
    ties[tiecount].x = x;
    ties[tiecount].y = y;
    tiecount++;
    return 1;
}

static int halfway(struct loc *a, struct loc *b, long x, long y)        /* a is half of x,y from b */
{
    if (x % 2 != 0 || y % 2 != 0) {
        error = "Not on the grid\n";
        return 0;
    }
    return tie(a, b, x / 2, y / 2);
}

/* one between line. if we know how far apart two of the three are,
   we know the third too */
static int single(struct between *s)
{
    struct loc *mid = s->mid, *a = s->a, *b = s->b;

    if (tied(a, b) && !tied(mid, a))            /* mid is halfway from a to b */
        return halfway(mid, a, b->x - a->x, b->y - a->y);
    if (tied(mid, a) && !tied(mid, b))          /* b is as far past mid as a is before it */
        return tie(b, mid, mid->x - a->x, mid->y - a->y);
    if (tied(mid, b) && !tied(mid, a))          /* and the same for a */
        return tie(a, mid, mid->x - b->x, mid->y - b->y);
    return 0;
}

/* two between lines, s and another with mid, a and b. move both ends of s
   and its middle moves half of each. so if we know how far two of the
   middles, the a ends and the b ends are apart, we know the third too */
static int pair(struct between *s, struct loc *mid, struct loc *a, struct loc *b)
{
    int mids = tied(mid, s->mid);
    int as = tied(a, s->a);
    int bs = tied(b, s->b);
    long mx = mid->x - s->mid->x, my = mid->y - s->mid->y;      /* how far apart, if tied */
    long ax = a->x - s->a->x, ay = a->y - s->a->y;
    long bx = b->x - s->b->x, by = b->y - s->b->y;

    if (as && bs && !mids)
        return halfway(mid, s->mid, ax + bx, ay + by);
    if (mids && as && !bs)
        return tie(b, s->b, 2 * mx - ax, 2 * my - ay);
    if (mids && bs && !as)
        return tie(a, s->a, 2 * mx - bx, 2 * my - by);
    return 0;
}

static void say(const char *s)          /* add text to result */
{
    while (*s != 0)
        *end++ = *s++;
    *end = 0;
}

static void decimal(long n)             /* add number to result */
{
    char digits[12];
    int i = 0;

    if (n < 0) {
        *end++ = '-';
        n = -n;
    }
    do {                                /* last digit first */
        digits[i++] = '0' + n % 10;
        n /= 10;
    } while (n != 0);
    while (i != 0)
        *end++ = digits[--i];
    *end = 0;
}

static void result(const char *name)    /* add name and x,y to result */
{
    struct loc *l;

    p = name;
    l = lookup();
    say(name);
    say(" ");
    if (!tied(l, locs)) {               /* no way to tell how far from 0,0 */
        say("unknown\n");
        return;
    }
    decimal((l->x - locs->x) / 2);
    say(",");
    decimal((l->y - locs->y) / 2);
    say("\n");
}

static void name(struct loc *l)         /* add name of location to result */
{
    const char *s;

    for (s = l->name; *s >= 'A'; s++)
        *end++ = *s;
    *end = 0;
}

/* find the way from l to another location along the ties, not going back
   over the tie we came from. add the steps to result on the way back, so
   the far end comes out first */
static int path(struct loc *l, struct loc *to, struct tie *from)
{
    struct tie *t;
    struct loc *next;

    if (l == to)
        return 1;
    for (t = ties; t != ties + tiecount; t++) {
        if (t == from || (t->a != l && t->b != l))
            continue;
        next = t->a == l ? t->b : t->a;
        if (!path(next, to, t))
            continue;
        name(next);
        say(l == locs ? " is at " : " is ");
        decimal((t->a == l ? -t->x : t->x) / 2);
        say(",");
        decimal((t->a == l ? -t->y : t->y) / 2);
        if (l != locs) {
            say(" from ");
            name(l);
        }
        say(t < ties + said ? "\n" : ", worked out\n");
        return 1;
    }
    return 0;
}

static void read(void)                  /* read the lines, tie what they say straight out */
{
    struct between *s;
    struct loc *l;
    long x, y;

    locs->name = "";                    /* 0,0 has no name */
    locs->parent = locs;
    count = 1;

    for (p = input; *p != 0; p++) {     /* one line at a time, p++ skips the newline */
        l = lookup();
        skip(" is ");
        if (*p == 'a') {                /* l is at x,y */
            skip("at ");
            x = number();
            skip(",");
            y = number();
            tie(l, locs, 2 * x, 2 * y);
        } else if (*p == 'b') {         /* l is between a and b, keep for later */
            if (betweens == MAXLINES) {
                error = "Too many lines\n";
                return;
            }
            s = &lines[betweens++];
            s->mid = l;
            skip("between ");
            s->a = lookup();
            skip(" and ");
            s->b = lookup();
        } else {                        /* l is x,y from a */
            x = number();
            skip(",");
            y = number();
            skip(" from ");
            tie(l, lookup(), 2 * x, 2 * y);
        }
    }
}

static void solve(void)                 /* go over the between lines until nothing new comes out */
{
    struct between *s, *t;
    int news;

    said = tiecount;

    do {
        news = 0;
        for (s = lines; s != lines + betweens; s++) {
            news |= single(s);
            for (t = s + 1; t != lines + betweens; t++) {
                news |= pair(s, t->mid, t->a, t->b);
                news |= pair(s, t->mid, t->b, t->a);    /* a and b can be either way around */
            }
        }
    } while (news && error == 0);
}

const char input[] =                    /* puzzle input, one string per line */
#include "input.h"
;
