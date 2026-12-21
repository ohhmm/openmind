#include <omnn/math/Valuable.h>

int main()
{
    omnn::math::Valuable value(2);
    value += 3;
    return value == 5 ? 0 : 1;
}
