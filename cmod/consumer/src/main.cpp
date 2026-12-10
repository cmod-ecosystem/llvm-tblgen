// Prints three values of the enum llvm-tblgen generated from Intrinsics.td.
#include <cstdio>

namespace intrinsic {
enum ID : unsigned {
  not_intrinsic = 0,
#define GET_INTRINSIC_ENUM_VALUES
#include "consumer/IntrinsicEnums.inc"
#undef GET_INTRINSIC_ENUM_VALUES
};
} // namespace intrinsic

int main() {
  std::printf("abs=%u acos=%u num_intrinsics=%u\n", unsigned(intrinsic::abs),
              unsigned(intrinsic::acos), unsigned(intrinsic::num_intrinsics));
}
