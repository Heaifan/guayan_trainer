/// 常用城市经度表（用于真太阳时修正）。
library;

class CityLongitude {
  const CityLongitude(this.name, this.longitude);

  final String name;
  final double longitude;
}

const List<CityLongitude> baziCityLongitudes = [
  CityLongitude('北京时间（基准）', 120.00),
  CityLongitude('北京', 116.40),
  CityLongitude('上海', 121.47),
  CityLongitude('广州', 113.26),
  CityLongitude('深圳', 114.06),
  CityLongitude('杭州', 120.15),
  CityLongitude('南京', 118.80),
  CityLongitude('苏州', 120.58),
  CityLongitude('成都', 104.07),
  CityLongitude('重庆', 106.55),
  CityLongitude('武汉', 114.30),
  CityLongitude('西安', 108.94),
  CityLongitude('郑州', 113.62),
  CityLongitude('长沙', 112.94),
  CityLongitude('天津', 117.20),
  CityLongitude('沈阳', 123.43),
  CityLongitude('哈尔滨', 126.53),
  CityLongitude('长春', 125.32),
  CityLongitude('济南', 117.12),
  CityLongitude('青岛', 120.38),
  CityLongitude('福州', 119.30),
  CityLongitude('厦门', 118.09),
  CityLongitude('合肥', 117.23),
  CityLongitude('南昌', 115.86),
  CityLongitude('石家庄', 114.51),
  CityLongitude('太原', 112.55),
  CityLongitude('昆明', 102.83),
  CityLongitude('贵阳', 106.63),
  CityLongitude('南宁', 108.37),
  CityLongitude('海口', 110.20),
  CityLongitude('兰州', 103.83),
  CityLongitude('西宁', 101.78),
  CityLongitude('银川', 106.23),
  CityLongitude('呼和浩特', 111.75),
  CityLongitude('乌鲁木齐', 87.62),
  CityLongitude('拉萨', 91.11),
  CityLongitude('香港', 114.17),
  CityLongitude('澳门', 113.54),
  CityLongitude('台北', 121.56),
];
