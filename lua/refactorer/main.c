extern int extern_var;
static int static_var = 123;
extern int extern_func(int i);
struct gurk {
  int a;
};
enum WorkDays {
  MONDAY,
  TUESDAY,
  WEDNESDAY,
  THURSDAY,
  FRIDAY,
};

typedef enum Weekend { SATURDAY, SUNDAY } Weekend_T;

typedef struct object {
  int a;
} object_t;
int global_var = 123;

int my_func(int i);
int main() { return my_func(0); }

int my_func(int i) { return i + 123; }
