struct gurk {
  int a;
};

typedef struct object {
  int a;
} object_t;

enum WorkDays {
  MONDAY,
  TUESDAY,
  WEDNESDAY,
  THURSDAY,
  FRIDAY,
};
typedef enum Weekend { SATURDAY, SUNDAY } Weekend_T;
int global_var = 123;
static int static_var = 123;
extern int extern_var;

extern int extern_func(int i);

int my_func(int i);

int main() { return my_func(0); }
int my_func(int i) { return i + 123; }
