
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

extern int extern_var;
extern int extern_func(int i);
static int static_var = 123;
int my_func(int i);

typedef enum Weekend { SATURDAY, SUNDAY } Weekend_T;

typedef struct object {
  int a;
} object_t;

int global_var = 123;

int main() { return my_func(0); }
int my_func(int i) { return i + 123; }
