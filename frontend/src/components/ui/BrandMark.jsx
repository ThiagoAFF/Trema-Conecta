export default function BrandMark({ size = 36 }) {
  return (
    <img
      src="/logo-trama-conecta.svg"
      width={size}
      height={size}
      alt=""
      aria-hidden="true"
      draggable="false"
      style={{ objectFit: 'contain', flexShrink: 0 }}
    />
  );
}
