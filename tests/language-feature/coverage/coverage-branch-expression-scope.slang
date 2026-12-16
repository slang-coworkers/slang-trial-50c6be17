// Verifies the branch coverage scope for expression-level control flow.
// A scalar `?:` and a short-circuiting `&&` / `||` each contribute a true
// and a false arm, in a function body or in a `static` variable initializer,
// including a `static` member of a generic type.
// Forms that evaluate every operand unconditionally (vector `?:`, vector
// `&&` / `||`, and `&&` / `||` under `-disable-short-circuit`) contribute
// none.

//TEST:SIMPLE(filecheck=CHECK):-target cpp -stage compute -entry computeMain -trace-branch-coverage
//TEST:SIMPLE(filecheck=EAGER):-target cpp -stage compute -entry computeMain -trace-branch-coverage -disable-short-circuit

RWStructuredBuffer<uint> outputBuffer;

static uint gThreshold = 2u;
static bool gEnabled = (gThreshold != 0u) && (gThreshold != 2u);
static uint gPicked = (gThreshold == 2u) ? 1u : 0u;

struct Holder<T>
{
    static uint threshold = 3u;
    static bool enabled = (threshold == 0u) || (threshold == 3u);
}

[shader("compute")]
[numthreads(1, 1, 1)]
void computeMain(uint3 tid : SV_DispatchThreadID)
{
    uint value = tid.x;
    if ((tid.x != 0u) && (tid.y != 0u))
        value += 1u;
    else
        value += 2u;

    value += (tid.z != 0u) ? 3u : 4u;

    // The vector forms below lower to element-wise operations without
    // control flow, so they add no branch counters.
    bool2 cond = tid.xy != uint2(0u);
    uint2 picked = cond ? uint2(5u) : uint2(6u);
    bool2 both = cond && (tid.yz != uint2(0u));
    bool2 either = cond || (tid.yz != uint2(0u));
    value += picked.x + uint(both.y) + uint(either.x);

    outputBuffer[0] = value + uint(gEnabled) + gPicked + uint(Holder<int>.enabled);
}

// The three `static` initializers, the `if` condition's `&&`, the `if`/`else`,
// and the scalar `?:` in the function body contribute two branch counters each.
//CHECK-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(0\)}}
//CHECK-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(1\)}}
//CHECK-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(2\)}}
//CHECK-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(3\)}}
//CHECK-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(4\)}}
//CHECK-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(5\)}}
//CHECK-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(6\)}}
//CHECK-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(7\)}}
//CHECK-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(8\)}}
//CHECK-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(9\)}}
//CHECK-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(10\)}}
//CHECK-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(11\)}}
//CHECK-NOT: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(12\)}}

// Under `-disable-short-circuit` every `&&` / `||` evaluates its operands
// without branching, so only the `if`/`else` and the two scalar `?:` remain.
//EAGER-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(0\)}}
//EAGER-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(1\)}}
//EAGER-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(2\)}}
//EAGER-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(3\)}}
//EAGER-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(4\)}}
//EAGER-DAG: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(5\)}}
//EAGER-NOT: _slang_atomic_add_u64{{.*}}_slang_coverage{{.*int\(6\)}}
