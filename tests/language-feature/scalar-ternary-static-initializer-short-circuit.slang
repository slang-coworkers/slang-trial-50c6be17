// Verify that a ternary operator with a scalar condition in the initializer
// of a `static` global variable evaluates only the taken operand, as it does
// in a function body.

//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cpu -compute -shaderobj -output-using-type
//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-vk -compute -shaderobj -output-using-type
//TEST(compute):COMPARE_COMPUTE(filecheck-buffer=CHECK):-cuda -compute -shaderobj -output-using-type

//TEST_INPUT:ubuffer(data=[0 0], stride=4):out,name=output
RWStructuredBuffer<uint> output;

static uint takenCount = 0u;
static uint untakenCount = 0u;

uint countTaken()
{
    takenCount++;
    return 1u;
}

uint countUntaken()
{
    untakenCount++;
    return 2u;
}

static uint picked = (takenCount == 0u) ? countTaken() : countUntaken();

[numthreads(1, 1, 1)]
void computeMain()
{
    output[0] = picked;
    output[1] = takenCount * 10u + untakenCount;
}

// CHECK: 1
// CHECK-NEXT: 10
