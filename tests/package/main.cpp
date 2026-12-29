#include <omnn/math/Valuable.h>
#include <omnn/storage/LevelDbCache.h>
#include <type_traits>

#if defined(OPENMIND_STORAGE_LEVELDB)
static_assert(std::is_destructible_v<omnn::storage::LevelDbCache>);
#endif

int main()
{
    omnn::math::Valuable value(2);
    value += 3;
    return value == 5 ? 0 : 1;
}
