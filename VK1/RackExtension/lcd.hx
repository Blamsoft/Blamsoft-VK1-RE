#define NUM_ROWS 6
#define NUM_COLS 18

class lcd_t {
private:
	// functions
	void print(int row, const char *s);
	void clear(void);
	// data
	TJBox_ObjectRef customPropertiesRef;
	int startTag;
public:
	lcd_t(const struct data *const properties);
	void update(void);
	const struct data *const properties;
};
